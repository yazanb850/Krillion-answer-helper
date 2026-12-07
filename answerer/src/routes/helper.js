import { Router } from 'express';
import { asInt, asString, badRequest, HttpError } from '../errors.js';

export function helperRoute({ matcher }) {
  const router = Router();

  router.get('/helper/:promptId', async (req, res) => {
    const promptId = asString(req.params.promptId, 'promptId', { max: 64 });
    const result = await matcher.helper(promptId);
    if (!result) throw new HttpError(404, `unknown prompt ${promptId}`);
    res.json(result);
  });

  router.get('/prompt-lookup', async (req, res) => {
    const query = asString(req.query.q, 'q', { max: 300 });
    const limit = asInt(req.query.limit, 'limit', { min: 1, max: 20 }) ?? 5;
    res.json(await matcher.lookup(query, { limit }));
  });

  router.get('/answers/search', async (req, res) => {
    const query = asString(req.query.q, 'q', { max: 300 });
    const limit = asInt(req.query.limit, 'limit', { min: 1, max: 100 }) ?? 20;
    if (!query.trim()) throw badRequest('q is required');
    const answers = await matcher.searchAnswers(query, { limit });
    res.json({ query, answers });
  });

  return router;
}
