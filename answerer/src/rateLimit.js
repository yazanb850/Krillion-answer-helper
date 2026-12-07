import { HttpError } from './errors.js';

/**
 * Sliding-window limiter per IP. In-memory on purpose: the API is a single
 * trusted local process, and the limits are there to protect the game's API and
 * this server from accidental floods, not to police authenticated users.
 */
export function createRateLimit({ windowMs = 60_000, limit, skip = () => false }) {
  if (!Number.isFinite(limit) || limit <= 0) throw new Error('rate limit must be positive');
  const hits = new Map(); // ip -> number[] (timestamps)

  const cleanup = setInterval(() => {
    const cutoff = Date.now() - windowMs;
    for (const [ip, stamps] of hits) {
      const fresh = stamps.filter((stamp) => stamp > cutoff);
      if (fresh.length === 0) hits.delete(ip);
      else hits.set(ip, fresh);
    }
  }, windowMs);
  cleanup.unref?.();

  const middleware = (req, res, next) => {
    if (skip(req)) return next();
    const ip = req.ip ?? req.socket?.remoteAddress ?? 'unknown';
    const now = Date.now();
    const cutoff = now - windowMs;
    const stamps = (hits.get(ip) ?? []).filter((stamp) => stamp > cutoff);
    if (stamps.length >= limit) {
      const retryAfterSeconds = Math.max(1, Math.ceil((stamps[0] + windowMs - now) / 1000));
      res.setHeader('retry-after', String(retryAfterSeconds));
      return next(new HttpError(429, 'too many requests'));
    }
    stamps.push(now);
    hits.set(ip, stamps);
    return next();
  };

  middleware.stop = () => clearInterval(cleanup);
  return middleware;
}

/** JSON body size guard, applied before parsing. */
export function limitBody(maxBytes) {
  return (req, res, next) => {
    const length = Number(req.headers['content-length'] ?? 0);
    if (Number.isFinite(length) && length > maxBytes) {
      return next(new HttpError(413, 'request body too large'));
    }
    return next();
  };
}
