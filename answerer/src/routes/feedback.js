import { randomUUID } from 'node:crypto';
import { Router } from 'express';
import { recomputeAnswerStats } from '../aggregates.js';
import { asInt, asString, badRequest, HttpError } from '../errors.js';
import { normalize } from '../text.js';

const KINDS = { accepted: 'ACCEPTED', rejected: 'REJECTED', offered: 'MANUAL' };

export function feedbackRoute({ db }) {
  const router = Router();

  router.post('/feedback', async (req, res) => {
    const body = req.body ?? {};
    const promptId = asString(body.promptId, 'promptId', { max: 64 });
    const answerText = asString(body.answer, 'answer', { max: 200 });
    const outcome = asString(body.outcome, 'outcome', { max: 16 }).toLowerCase();
    const kind = KINDS[outcome];
    if (!kind) throw badRequest('outcome must be accepted, rejected or offered');
    const points = asInt(body.points, 'points', { min: 0, max: 100 });
    const eventId = asString(body.eventId, 'eventId', { required: false, max: 80 });
    const source = asString(body.source, 'source', { required: false, max: 64 }) ?? 'userscript';

    const { rows: prompts } = await db.query('SELECT id FROM prompts WHERE id = $1', [promptId]);
    if (prompts.length === 0) throw new HttpError(404, `unknown prompt ${promptId}`);

    const answerNorm = normalize(answerText);
    if (!answerNorm) throw badRequest('answer must contain at least one letter or digit');
    const dedupeKey = `feedback:${eventId ?? randomUUID()}`;

    await db.transaction(async (client) => {
      await client.query(
        `INSERT INTO answers (prompt_id, text, text_norm, value, tier, created_at, updated_at)
         VALUES ($1, $2, $3, COALESCE($4, 0), NULL, now(), now())
         ON CONFLICT (prompt_id, text) DO UPDATE
           SET value = GREATEST(answers.value, COALESCE($4, answers.value)),
               updated_at = now()`,
        [promptId, answerText, answerNorm, points],
      );
      await client.query(
        `INSERT INTO answer_observations
           (dedupe_key, prompt_id, answer_text, answer_norm, kind, tier, points, source)
         VALUES ($1, $2, $3, $4, $5, NULL, $6, $7)
         ON CONFLICT (dedupe_key) DO NOTHING`,
        [dedupeKey, promptId, answerText, answerNorm, kind, points, source],
      );
    });

    await recomputeAnswerStats(db, promptId);

    const { rows } = await db.query(
      `SELECT text, value, confirmations, contradictions, verified
         FROM answers WHERE prompt_id = $1 AND text = $2`,
      [promptId, answerText],
    );

    res.json({ stored: true, promptId, outcome, answer: rows[0] ?? null });
  });

  return router;
}
