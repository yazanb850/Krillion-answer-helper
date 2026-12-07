import { createHash, randomUUID } from 'node:crypto';
import { Router } from 'express';
import { recomputeAnswerStats } from '../aggregates.js';
import { asInt, asString, badRequest } from '../errors.js';
import { buildCategory, normalize, pointsForTier } from '../text.js';

const MAX_PROMPTS = 200;
const MAX_ANSWERS = 200;

function parseAnswerEntry(entry, where) {
  if (typeof entry === 'string') {
    const text = asString(entry, where, { max: 100 });
    return { text, tier: null, points: null, kind: 'MANUAL' };
  }
  if (Array.isArray(entry) && entry.length >= 2) {
    const tier = asInt(entry[0], `${where}[0]`, { min: 0, max: 5, required: true });
    const text = asString(entry[1], `${where}[1]`, { max: 100 });
    return { text, tier, points: pointsForTier(tier), kind: 'BANK' };
  }
  throw badRequest(`${where} must be a string or [tier, text]`);
}

function parseAnswers(raw, index) {
  if (raw === undefined || raw === null) return [];
  if (!Array.isArray(raw)) throw badRequest(`prompts[${index}].answers must be an array`);
  if (raw.length > MAX_ANSWERS) {
    throw badRequest(`prompts[${index}].answers must contain at most ${MAX_ANSWERS} entries`);
  }
  return raw.map((entry, i) => parseAnswerEntry(entry, `prompts[${index}].answers[${i}]`));
}

function parsePrompts(raw) {
  if (!Array.isArray(raw) || raw.length === 0) {
    throw badRequest('prompts must be a non-empty array');
  }
  if (raw.length > MAX_PROMPTS) throw badRequest(`prompts must contain at most ${MAX_PROMPTS} entries`);
  const seen = new Set();
  return raw.map((entry, index) => {
    if (!entry || typeof entry !== 'object') throw badRequest(`prompts[${index}] must be an object`);
    const id = asString(entry.id, `prompts[${index}].id`, { max: 64 });
    if (seen.has(id)) throw badRequest(`prompt ${id} appears twice in this batch`);
    seen.add(id);
    const text = asString(entry.text, `prompts[${index}].text`, { max: 500 });
    const level = asInt(entry.level, `prompts[${index}].level`, { min: 0, max: 99 });
    return { id, text, level, answers: parseAnswers(entry.answers, index) };
  });
}

function payloadHash(prompts) {
  const canonical = [...prompts]
    .sort((a, b) => a.id.localeCompare(b.id))
    .map((prompt) => ({
      id: prompt.id,
      text: prompt.text,
      level: prompt.level,
      answers: prompt.answers.map((answer) => [answer.tier, answer.text]),
    }));
  return createHash('sha256').update(JSON.stringify(canonical)).digest('hex');
}

async function writePrompt(client, prompt, source, batchId) {
  const textNorm = normalize(prompt.text);
  const cat = buildCategory(prompt.text, prompt.level);
  await client.query(
    `INSERT INTO prompts (id, text, text_norm, cat, level, deal_seen, created_at, updated_at)
     VALUES ($1, $2, $3, $4, $5, 1, now(), now())
     ON CONFLICT (id) DO UPDATE
       SET text = EXCLUDED.text,
           text_norm = EXCLUDED.text_norm,
           cat = EXCLUDED.cat,
           level = EXCLUDED.level,
           deal_seen = prompts.deal_seen + 1,
           last_seen_at = now(),
           updated_at = now()`,
    [prompt.id, prompt.text, textNorm, cat, prompt.level],
  );

  for (const answer of prompt.answers) {
    const answerNorm = normalize(answer.text);
    if (!answerNorm) continue;
    const dedupeKey = `upload:${batchId}:${prompt.id}:${answer.kind}:${answer.tier ?? 'x'}:${answerNorm}`;
    await client.query(
      `INSERT INTO answer_observations
         (dedupe_key, prompt_id, answer_text, answer_norm, kind, tier, points, source)
       VALUES ($1, $2, $3, $4, $5, $6, $7, $8)
       ON CONFLICT (dedupe_key) DO NOTHING`,
      [dedupeKey, prompt.id, answer.text, answerNorm, answer.kind, answer.tier, answer.points, source],
    );
    await client.query(
      `INSERT INTO answers (prompt_id, text, text_norm, value, tier, created_at, updated_at)
       VALUES ($1, $2, $3, COALESCE($4, 0), $5, now(), now())
       ON CONFLICT (prompt_id, text) DO UPDATE
         SET value = GREATEST(answers.value, COALESCE(EXCLUDED.value, 0)),
             tier = COALESCE(EXCLUDED.tier, answers.tier),
             text_norm = EXCLUDED.text_norm,
             updated_at = now()`,
      [prompt.id, answer.text, answerNorm, answer.points, answer.tier],
    );
  }
}

export function indexRoute({ db }) {
  const router = Router();

  router.post('/index', async (req, res) => {
    const body = req.body ?? {};
    const clientId = asString(body.clientId, 'clientId', { required: false, max: 64 }) ?? 'userscript';
    const source = asString(body.source, 'source', { required: false, max: 32 }) ?? 'userscript';
    const prompts = parsePrompts(body.prompts);
    const hash = payloadHash(prompts);

    const existing = await db.query('SELECT id FROM index_batches WHERE payload_hash = $1', [hash]);
    if (existing.rows.length > 0) {
      res.json({ duplicate: true, batchId: existing.rows[0].id, prompts: 0, answers: 0 });
      return;
    }

    const answerCount = prompts.reduce((sum, prompt) => sum + prompt.answers.length, 0);

    const batch = await db.transaction(async (client) => {
      const inserted = await client.query(
        `INSERT INTO index_batches (id, client_id, source, payload_hash, prompt_count, answer_count)
         VALUES ($1, $2, $3, $4, $5, $6)
         ON CONFLICT (payload_hash) DO NOTHING
         RETURNING id`,
        [randomUUID(), clientId, source, hash, prompts.length, answerCount],
      );
      if (inserted.rows.length === 0) return null;
      const batchId = inserted.rows[0].id;
      for (const prompt of prompts) {
        await writePrompt(client, prompt, source, batchId);
      }
      return batchId;
    });

    if (batch === null) {
      const raced = await db.query('SELECT id FROM index_batches WHERE payload_hash = $1', [hash]);
      res.json({ duplicate: true, batchId: raced.rows[0]?.id ?? null, prompts: 0, answers: 0 });
      return;
    }

    for (const prompt of prompts) {
      if (prompt.answers.length > 0) await recomputeAnswerStats(db, prompt.id);
    }

    res.status(201).json({
      duplicate: false,
      batchId: batch,
      prompts: prompts.length,
      answers: answerCount,
    });
  });

  return router;
}
