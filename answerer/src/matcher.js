import { blendSimilarity, createConfidence, semanticScore } from './confidence.js';
import { badRequest } from './errors.js';
import { normalize, promptSubjectKey, tokenize } from './text.js';

const MIN_PROMPT_SIMILARITY = 0.35;
const MIN_SEMANTIC_SIMILARITY = 0.4;
const CANDIDATE_LIMIT = 25;
const BAND_ORDER = { high: 3, medium: 2, low: 1, none: 0 };

const PROMPT_FIELDS = 'id, text, level';

// Cheap change marker for the prompt cache: count plus a hash sum of the text
// and level columns. The scraper writes prompts directly, so no write route can
// invalidate the cache; this query notices those writes instead.
const PROMPT_INDEX_FINGERPRINT = `
  SELECT count(*)::int AS n,
         COALESCE(sum(hashtext(text))::bigint, 0) AS texts,
         COALESCE(sum(hashtext(coalesce(level::text, '')))::bigint, 0) AS levels
    FROM prompts`;

function pickTokens(query) {
  const tokens = tokenize(query).filter((token) => token.length >= 4);
  tokens.sort((a, b) => b.length - a.length);
  return tokens.slice(0, 3);
}

/**
 * Prompt matching runs exact → fuzzy → semantic. The first pass that finds a
 * prompt wins for that prompt id, and the method is reported so callers can tell
 * a verified exact match from a weak guess.
 */
export function createMatcher({ db, config, logger }) {
  const confidence = createConfidence(config);

  // The equivalent pass compares a query against every prompt subject, so it
  // needs the prompts in memory. They are small rows and change rarely (a
  // crawl), so the list is cached until the fingerprint above changes.
  let promptIndex = { fingerprint: null, entries: [] };

  async function promptEntries() {
    const { rows } = await db.query(PROMPT_INDEX_FINGERPRINT);
    const row = rows[0];
    const fingerprint = `${row.n}:${row.texts}:${row.levels}`;
    if (promptIndex.fingerprint === fingerprint) return promptIndex.entries;

    const all = await db.query(`SELECT ${PROMPT_FIELDS} FROM prompts`);
    const entries = [];
    for (const prompt of all.rows) {
      const subjectKey = promptSubjectKey(prompt.text);
      if (subjectKey) entries.push({ ...prompt, subjectKey });
    }
    promptIndex = { fingerprint, entries };
    return entries;
  }

  async function equivalentPrompts(query) {
    const subjectKey = promptSubjectKey(query);
    if (!subjectKey) return [];
    const entries = await promptEntries();
    return entries
      .filter((entry) => entry.subjectKey === subjectKey)
      .map((entry) => ({ id: entry.id, text: entry.text, level: entry.level, sim: 1, method: 'equivalent' }));
  }

  async function loadAnswers(promptId) {
    const { rows } = await db.query(
      `SELECT text, value, confirmations, contradictions, verified
         FROM answers WHERE prompt_id = $1 ORDER BY value DESC, text ASC LIMIT 60`,
      [promptId],
    );
    return rows;
  }

  function rankAnswers(answers, similarity, method) {
    const scored = answers.map((answer) => {
      const { score, band } = confidence.answerConfidence({
        similarity,
        value: answer.value,
        confirmations: answer.confirmations,
        contradictions: answer.contradictions,
        verified: answer.verified,
        method,
      });
      return {
        text: answer.text,
        value: answer.value,
        confirmations: answer.confirmations,
        contradictions: answer.contradictions,
        verified: answer.verified,
        score,
        band,
      };
    });
    scored.sort((a, b) => b.score - a.score || BAND_ORDER[b.band] - BAND_ORDER[a.band]);
    return scored;
  }

  async function exactPrompts(norm) {
    const { rows } = await db.query(
      `SELECT ${PROMPT_FIELDS} FROM prompts WHERE text_norm = $1 LIMIT 5`,
      [norm],
    );
    return rows.map((row) => ({ ...row, sim: 1, method: 'exact' }));
  }

  async function fuzzyPrompts(norm) {
    const { rows } = await db.query(
      `SELECT ${PROMPT_FIELDS},
              similarity(text_norm, $1) AS trgm,
              word_similarity($1, text_norm) AS word
         FROM prompts
        WHERE text_norm % $1
           OR text_norm LIKE '%' || $1 || '%'
           OR $1 LIKE '%' || text_norm || '%'
        ORDER BY trgm DESC
        LIMIT ${CANDIDATE_LIMIT}`,
      [norm],
    );
    const results = [];
    for (const row of rows) {
      const sim = blendSimilarity({
        trgm: row.trgm,
        word: row.word,
        query: norm,
        text: row.text_norm,
      });
      if (sim >= MIN_PROMPT_SIMILARITY) {
        results.push({ id: row.id, text: row.text, level: row.level, sim, method: 'fuzzy' });
      }
    }
    return results;
  }

  async function semanticPrompts(norm, query) {
    const tokens = pickTokens(query);
    if (tokens.length === 0) return [];

    const clauses = tokens.map((_, index) => `text_norm LIKE '%' || $${index + 1} || '%'`);
    const { rows } = await db.query(
      `SELECT ${PROMPT_FIELDS} FROM prompts
        WHERE ${clauses.join(' OR ')}
        LIMIT ${CANDIDATE_LIMIT}`,
      tokens,
    );
    const results = [];
    for (const row of rows) {
      const sim = semanticScore(query, row.text);
      if (sim >= MIN_SEMANTIC_SIMILARITY) {
        results.push({ id: row.id, text: row.text, level: row.level, sim, method: 'semantic' });
      }
    }
    return results;
  }

  async function matchesFor(query, limit) {
    const norm = normalize(query);
    if (!norm) throw badRequest('q must contain at least one letter or digit');

    const byId = new Map();
    const collect = (rows) => {
      for (const row of rows) {
        if (!byId.has(row.id)) byId.set(row.id, row);
      }
    };

    collect(await exactPrompts(norm));
    // "What's an example of a bird that can't fly" is the same question as
    // "Name a bird that can't fly": same subject, different frame. Treating it
    // as equivalent makes AUTO answer it like an exact match instead of leaving
    // a capped fuzzy guess to be picked by hand.
    collect(await equivalentPrompts(query));
    collect(await fuzzyPrompts(norm));
    collect(await semanticPrompts(norm, query));

    const ranked = [...byId.values()]
      .sort((a, b) => b.sim - a.sim)
      .slice(0, Math.max(1, limit));

    const matches = [];
    for (const prompt of ranked) {
      const answers = rankAnswers(await loadAnswers(prompt.id), prompt.sim, prompt.method);
      const best = answers.find((answer) => answer.band !== 'none') ?? null;
      matches.push({
        promptId: prompt.id,
        prompt: prompt.text,
        level: prompt.level,
        similarity: prompt.sim,
        method: prompt.method,
        answers,
        best,
      });
    }
    return { normalized: norm, matches };
  }

  async function lookup(query, { limit = 5 } = {}) {
    const { normalized, matches } = await matchesFor(query, limit);
    const best = matches.find((match) => match.best !== null && match.best.band !== 'none') ?? null;
    logger.debug('lookup', {
      normalized,
      matches: matches.length,
      best: best ? { promptId: best.promptId, band: best.best.band } : null,
    });
    return {
      query,
      normalized,
      matches,
      best: best
        ? {
            promptId: best.promptId,
            prompt: best.prompt,
            answer: best.best.text,
            score: best.best.score,
            band: best.best.band,
            method: best.method,
          }
        : null,
    };
  }

  async function helper(promptId) {
    const { rows } = await db.query(
      `SELECT ${PROMPT_FIELDS}, cat FROM prompts WHERE id = $1`,
      [promptId],
    );
    const prompt = rows[0];
    if (!prompt) return null;
    const answers = rankAnswers(await loadAnswers(promptId), 1, 'exact');
    const best = answers.find((answer) => answer.band !== 'none') ?? null;
    return {
      promptId: prompt.id,
      prompt: prompt.text,
      level: prompt.level,
      cat: prompt.cat,
      answers,
      best,
      confidence: best?.band ?? 'none',
    };
  }

  async function searchAnswers(query, { limit = 20 } = {}) {
    const norm = normalize(query);
    if (!norm) throw badRequest('q must contain at least one letter or digit');
    const { rows } = await db.query(
      `SELECT a.prompt_id, p.text AS prompt, a.text, a.value, a.confirmations,
              a.contradictions, a.verified,
              GREATEST(similarity(a.text_norm, $1), similarity(p.text_norm, $1)) AS sim
         FROM answers a
         JOIN prompts p ON p.id = a.prompt_id
        WHERE a.text_norm % $1 OR p.text_norm % $1
        ORDER BY a.verified DESC, a.confirmations DESC, sim DESC, a.value DESC
        LIMIT $2`,
      [norm, Math.min(Math.max(limit, 1), 100)],
    );
    return rows;
  }

  return { lookup, helper, searchAnswers, matchesFor, confidence };
}
