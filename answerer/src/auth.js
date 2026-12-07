import { timingSafeEqual } from 'node:crypto';
import { HttpError } from './errors.js';

/**
 * When INDEX_TOKEN is set, write endpoints require the same value in the
 * "x-krillion-token" header. Unset means "open local API" as documented.
 */
export function createTokenGuard(token) {
  if (!token) return (_req, _res, next) => next();
  const expected = Buffer.from(token, 'utf8');

  return (req, _res, next) => {
    const raw = req.get('x-krillion-token');
    if (typeof raw !== 'string' || raw.length === 0) {
      return next(new HttpError(401, 'missing x-krillion-token'));
    }
    const supplied = Buffer.from(raw, 'utf8');
    if (supplied.length !== expected.length || !timingSafeEqual(supplied, expected)) {
      return next(new HttpError(401, 'invalid x-krillion-token'));
    }
    return next();
  };
}
