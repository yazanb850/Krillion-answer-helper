import express from 'express';
import { createTokenGuard } from './auth.js';
import { createChatBot } from './chat.js';
import { HttpError } from './errors.js';
import { createMatcher } from './matcher.js';
import { createRateLimit, limitBody } from './rateLimit.js';
import { aiAnswerRoute } from './routes/aiAnswer.js';
import { chatLogRoute } from './routes/chatLog.js';
import { directoryRoute } from './routes/directory.js';
import { feedbackRoute } from './routes/feedback.js';
import { healthRoute } from './routes/health.js';
import { helperRoute } from './routes/helper.js';
import { indexRoute } from './routes/index.js';
import { playersReadRoute, playersWriteRoute } from './routes/players.js';
import { statsRoute } from './routes/stats.js';

const BODY_LIMIT = '1mb';

/**
 * Cross-origin access is restricted to the one browser origin the userscript runs
 * on. Requests without an Origin header (curl, scripts) are allowed: this API is
 * loopback-only, and the header is informational for non-browser clients.
 *
 * The preflight also opts in to Private Network Access: without that header a
 * Chromium page loaded over HTTPS cannot reach this loopback listener at all.
 */
function originGuard(allowedOrigin, extraOrigins = new Set()) {
  const allowed = (origin) => origin === allowedOrigin || extraOrigins.has(origin);
  return (req, res, next) => {
    const origin = req.get('origin');
    if (!origin) return next();

    if (req.method === 'OPTIONS') {
      if (!allowed(origin)) return next(new HttpError(403, 'origin not allowed'));
      res.setHeader('access-control-allow-origin', origin);
      res.setHeader('vary', 'origin');
      res.setHeader('access-control-allow-methods', 'GET,POST,OPTIONS');
      res.setHeader('access-control-allow-headers', 'content-type,x-krillion-token');
      // Chrome blocks a public HTTPS page from POSTing to a loopback API unless
      // the preflight opts in (Private Network Access / Local Network Access).
      res.setHeader('access-control-allow-private-network', 'true');
      res.setHeader('access-control-allow-local-network', 'true');
      res.setHeader('access-control-max-age', '600');
      return res.status(204).end();
    }

    if (!allowed(origin)) return next(new HttpError(403, 'origin not allowed'));
    res.setHeader('access-control-allow-origin', origin);
    res.setHeader('vary', 'origin');
    return next();
  };
}

/** Express 4 does not catch rejected promises from handlers; route them to next(). */
function wrapAsyncHandlers(router) {
  for (const layer of router.stack) {
    if (!layer.route) continue;
    for (const item of layer.route.stack) {
      const fn = item.handle;
      item.handle = (req, res, next) => {
        try {
          const result = fn(req, res, next);
          if (result && typeof result.then === 'function') result.catch(next);
        } catch (error) {
          next(error);
        }
      };
    }
  }
  return router;
}

export function createApp({ db, config, logger }) {
  const app = express();
  app.disable('x-powered-by');
  app.set('trust proxy', false);

  const matcher = createMatcher({ db, config, logger: logger.child({ part: 'matcher' }) });
  const chatBot = createChatBot({ db, matcher, logger: logger.child({ part: 'chat' }) });

  // The local dashboard talks to the API from its own origin, which is not the
  // game origin the userscript uses.
  const localOrigins = new Set([
    `http://127.0.0.1:${config.port}`,
    `http://localhost:${config.port}`,
  ]);
  app.use(originGuard(config.allowedOrigin, localOrigins));
  app.use(limitBody(1024 * 1024));
  app.use(express.json({ limit: BODY_LIMIT }));

  app.use(createRateLimit({ limit: config.rateLimitPerMin, skip: (req) => req.method === 'OPTIONS' }));
  app.use(createRateLimit({ limit: config.rateLimitWritePerMin, skip: (req) => req.method !== 'POST' }));

  const tokenGuard = createTokenGuard(config.indexToken);

  // Read routes are public; tokenGuard only covers the write routes below it.
  app.use(
    wrapAsyncHandlers(healthRoute({ db, config })),
    wrapAsyncHandlers(directoryRoute()),
    wrapAsyncHandlers(playersReadRoute({ db, config })),
    wrapAsyncHandlers(statsRoute({ db })),
    wrapAsyncHandlers(helperRoute({ matcher })),
    tokenGuard,
    wrapAsyncHandlers(playersWriteRoute({ db, config, logger: logger.child({ part: 'players' }) })),
    wrapAsyncHandlers(indexRoute({ db })),
    wrapAsyncHandlers(feedbackRoute({ db })),
    wrapAsyncHandlers(chatLogRoute({ chatBot })),
    wrapAsyncHandlers(aiAnswerRoute({ config })),
  );

  app.use((req, res) => {
    res.status(404).json({
      error: 'not_found',
      message: `${req.method} ${req.path} is not an endpoint`,
    });
  });

  app.use((error, _req, res, _next) => {
    const status =
      error instanceof HttpError
        ? error.status
        : error?.type === 'entity.parse.failed'
          ? 400
          : error?.type === 'entity.too.large'
            ? 413
            : 500;
    if (status >= 500) {
      logger.error('unhandled request failure', {
        error: error instanceof Error ? error.message : String(error),
      });
    }
    if (res.headersSent) return;
    res.status(status).json({
      error: status >= 500 ? 'internal_error' : error instanceof HttpError ? error.message : 'bad_request',
      ...(error?.details ? { details: error.details } : {}),
    });
  });

  return app;
}
