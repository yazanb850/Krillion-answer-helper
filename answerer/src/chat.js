import { LANGUAGES, resolveLanguage, translate } from './chatI18n.js';

const PREFIX = /^\s*\/(?:p|portik)\b/i;
const MAX_SESSIONS = 2_000;

/**
 * Session state is intentionally in memory: language choice and mute live for the
 * life of the process, keyed by room + author. They are not persisted because
 * they are cosmetic and resetting them on restart is harmless.
 */
export function createChatBot({ db, matcher, logger }) {
  const languages = new Map();
  const muted = new Set();

  const keyFor = (roomId, author) => `${roomId ?? 'global'}:${author}`;

  function trimSession() {
    if (languages.size <= MAX_SESSIONS) return;
    const first = languages.keys().next();
    if (!first.done) languages.delete(first.value);
  }

  function languageFor(roomId, author, requested) {
    const resolved = resolveLanguage(requested);
    if (resolved) return resolved;
    return languages.get(keyFor(roomId, author)) ?? 'english';
  }

  async function statsValues() {
    const { rows } = await db.query(`
      SELECT
        (SELECT count(*)::int FROM prompts) AS prompts,
        (SELECT count(*)::int FROM answers) AS answers,
        (SELECT count(*)::int FROM answers WHERE verified) AS verified,
        (SELECT count(*)::int FROM prompt_spreads) AS spread
    `);
    return rows[0] ?? { prompts: 0, answers: 0, verified: 0, spread: 0 };
  }

  async function execute({ roomId, author, lang, commandLine }) {
    const key = keyFor(roomId, author);
    const language = languageFor(roomId, author, lang);
    const isMuted = muted.has(key);

    const tokens = commandLine.trim().split(/\s+/);
    const command = (tokens[0] ?? '').toLowerCase();
    const rest = tokens.slice(1);
    const argument = rest.join(' ').trim();

    if (command === 'lang' || command === 'language') {
      const next = resolveLanguage(argument);
      if (!next) {
        return { reply: translate(language, 'invalidLanguage'), language };
      }
      languages.set(key, next);
      trimSession();
      return { reply: translate(next, 'languageSet', { language: next }), language: next };
    }

    if (command === 'mute') {
      if (isMuted) return { reply: translate(language, 'muted'), language };
      muted.add(key);
      return { reply: translate(language, 'muted'), language };
    }

    if (command === 'unmute') {
      if (!isMuted) return { reply: translate(language, 'unmuted'), language };
      muted.delete(key);
      return { reply: translate(language, 'unmuted'), language };
    }

    // Everything below is a regular reply, so mute suppresses it.
    if (isMuted) return { reply: null, language };

    if (command === 'about') return { reply: translate(language, 'about'), language };

    if (command === 'help' || command === '') {
      return { reply: translate(language, 'help', { languages: LANGUAGES.join(', ') }), language };
    }

    if (command === 'stats') {
      const values = await statsValues();
      return { reply: translate(language, 'stats', values), language };
    }

    if (command === 'ans' || command === 'answer' || command === 'say') {
      if (!argument) return { reply: translate(language, 'help'), language };
      const result = await matcher.lookup(argument, { limit: 3 });
      const best = result.best;
      if (!best) {
        return { reply: translate(language, 'noAnswer', { query: argument }), language };
      }
      return {
        reply: translate(language, 'answerPrefix', {
          query: argument,
          answer: best.answer,
          band: best.band,
          score: best.score.toFixed(2),
        }),
        language,
      };
    }

    return { reply: translate(language, 'unknown'), language };
  }

  /**
   * Handle one chat line. Non-command lines are stored but not answered.
   * Returns {stored, reply, language, isCommand}.
   */
  async function handleLine({ author, roomId = null, text, lang = null, source = 'userscript' }) {
    const body = String(text ?? '').trim();
    if (!body) return { stored: false, reply: null, language: lang ?? 'english', isCommand: false };
    if (body.length > 400) {
      return { stored: false, reply: null, language: lang ?? 'english', isCommand: false, error: 'message too long' };
    }

    const match = PREFIX.exec(body);
    const isCommand = match !== null;
    let reply = null;
    let language = languageFor(roomId, author, lang);

    if (isCommand) {
      const result = execute({
        roomId,
        author,
        lang,
        commandLine: body.slice(match[0].length),
      });
      const resolved = await result;
      reply = resolved.reply;
      language = resolved.language;
    }

    await db.query(
      `INSERT INTO chat_logs (room_id, author, text, lang, is_command, source, reply)
       VALUES ($1, $2, $3, $4, $5, $6, $7)`,
      [roomId, author, body, language, isCommand, source, reply],
    );

    logger.debug('chat line', { roomId, author, isCommand, replied: reply !== null });
    return { stored: true, reply, language, isCommand };
  }

  return { handleLine, execute };
}
