import { existsSync } from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { config as loadEnv } from 'dotenv';

const here = path.dirname(fileURLToPath(import.meta.url));
const candidates = [
  path.resolve(process.cwd(), '.env'),
  path.resolve(process.cwd(), '../.env'),
  path.resolve(here, '../../.env'),
];
for (const candidate of candidates) {
  if (existsSync(candidate) && !loadEnv({ path: candidate }).error) break;
}

function required(name) {
  const value = process.env[name];
  if (value === undefined || value.trim() === '') {
    throw new Error(`${name} is not set. Copy .env.example to .env in the repository root.`);
  }
  return value;
}

function number(name, fallback) {
  const raw = process.env[name];
  if (raw === undefined || raw.trim() === '') return fallback;
  const value = Number(raw);
  if (!Number.isFinite(value)) throw new Error(`${name} must be a number, got "${raw}"`);
  return value;
}

function int(name, fallback) {
  const value = number(name, fallback);
  if (!Number.isInteger(value)) throw new Error(`${name} must be an integer`);
  return value;
}

const confLow = number('CONF_LOW', 0.35);
const confMedium = number('CONF_MEDIUM', 0.55);
const confHigh = number('CONF_HIGH', 0.75);
if (!(confLow > 0 && confLow < confMedium && confMedium < confHigh && confHigh <= 1)) {
  throw new Error('CONF_LOW < CONF_MEDIUM < CONF_HIGH <= 1 is required');
}

export const config = {
  databaseUrl: required('DATABASE_URL'),
  host: process.env.API_HOST ?? '127.0.0.1',
  port: int('API_PORT', 3001),
  allowedOrigin: process.env.API_ALLOWED_ORIGIN ?? 'https://playdaily.org',
  logLevel: process.env.LOG_LEVEL ?? 'info',
  rateLimitPerMin: int('RATE_LIMIT_PER_MIN', 300),
  rateLimitWritePerMin: int('RATE_LIMIT_WRITE_PER_MIN', 60),
  indexToken: process.env.INDEX_TOKEN?.trim() || null,
  // A diver counts as online when a client saw them this recently.
  onlineWindowSeconds: int('ONLINE_WINDOW_MIN', 10) * 60,
  // The game's public leaderboard, read only by POST /players/board.
  boardUrl: process.env.KRION_DUEL_BOARD_URL?.trim() || 'https://playdaily.org/api/krillion/duel/board',
  boardUserAgent:
    process.env.SCRAPER_USER_AGENT?.trim() || 'KrillionIndexer/1.0 (local research crawler)',
  aiEnabled: (process.env.AI_ENABLED ?? 'false').toLowerCase() === 'true',
  confLow,
  confMedium,
  confHigh,
  version: '1.0.0',
};
