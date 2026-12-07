import { Router } from 'express';

const startedAt = Date.now();

export function healthRoute({ db, config }) {
  const router = Router();

  router.get('/health', async (_req, res) => {
    try {
      await db.query('SELECT 1 AS ok');
      res.json({
        ok: true,
        service: 'krillion-answerer',
        version: config.version,
        database: 'up',
        aiEnabled: config.aiEnabled,
        uptimeSeconds: Math.round((Date.now() - startedAt) / 1000),
      });
    } catch (error) {
      res.status(503).json({
        ok: false,
        service: 'krillion-answerer',
        version: config.version,
        database: 'down',
        error: error instanceof Error ? error.message : String(error),
      });
    }
  });

  return router;
}
