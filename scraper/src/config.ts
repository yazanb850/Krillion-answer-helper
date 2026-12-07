import { existsSync } from 'node:fs';
import path from 'node:path';
import { config as loadEnv } from 'dotenv';

/**
 * The whole project is configured from one .env file at the repository root.
 * The scraper is normally started from scraper/ (npm scripts) or from the repo
 * root, so probe both locations instead of assuming a cwd.
 */
function loadRootEnv(): void {
  const candidates = [
    path.resolve(process.cwd(), '.env'),
    path.resolve(process.cwd(), '../.env'),
    path.resolve(process.cwd(), '../../.env'),
  ];
  for (const candidate of candidates) {
    if (existsSync(candidate) && !loadEnv({ path: candidate }).error) return;
  }
}

loadRootEnv();

function int(name: string, fallback: number): number {
  const raw = process.env[name];
  if (raw === undefined || raw.trim() === '') return fallback;
  const value = Number.parseInt(raw, 10);
  if (!Number.isFinite(value)) throw new Error(`${name} must be an integer, got "${raw}"`);
  return value;
}

function required(name: string): string {
  const value = process.env[name];
  if (value === undefined || value.trim() === '') {
    throw new Error(`${name} is not set. Copy .env.example to .env in the repository root.`);
  }
  return value;
}

export const config = {
  databaseUrl: required('DATABASE_URL'),
  apiBaseUrl: (process.env.KRION_API_BASE ?? 'https://playdaily.org').replace(/\/+$/, ''),
  minIntervalMs: int('SCRAPER_MIN_INTERVAL_MS', 950),
  maxRetries: int('SCRAPER_MAX_RETRIES', 6),
  maxWaitSeconds: int('SCRAPER_MAX_WAIT_SECONDS', 180),
  userAgent:
    process.env.SCRAPER_USER_AGENT ?? 'KrillionIndexer/1.0 (local research crawler)',
  logLevel: process.env.LOG_LEVEL ?? 'info',
} as const;
