import { Router } from 'express';

/**
 * AI fallback is disabled in v1. When AI_ENABLED is on, this endpoint answers
 * 501 rather than pretending: no model integration ships in this version.
 */
export function aiAnswerRoute({ config }) {
  const router = Router();

  router.post('/ai-answer', (req, res) => {
    if (!config.aiEnabled) {
      res.status(503).json({ error: 'ai_disabled', message: 'AI fallback is disabled (AI_ENABLED=false).' });
      return;
    }
    const prompt = typeof req.body?.prompt === 'string' ? req.body.prompt.trim() : '';
    res.status(501).json({
      error: 'ai_not_implemented',
      message: 'AI_ENABLED is set but this version ships without a model integration.',
      prompt,
    });
  });

  return router;
}
