#!/usr/bin/env node
// Prepares TEST_DATABASE_URL for the API tests: applies Prisma migrations and
// truncates every table. Refuses to run against the same URL as DATABASE_URL so
// a misconfigured .env can never wipe the development data.
import { spawnSync } from 'node:child_process';
import { existsSync } from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import pg from 'pg';
import { config as loadEnv } from 'dotenv';

const answererDir = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const rootDir = path.resolve(answererDir, '..');
const envFile = path.join(rootDir, '.env');
if (existsSync(envFile)) loadEnv({ path: envFile });

const testUrl = process.env.TEST_DATABASE_URL;
if (!testUrl) {
  console.error('TEST_DATABASE_URL is not set (copy .env.example to .env).');
  process.exit(1);
}
if (process.env.DATABASE_URL && normalizeUrl(testUrl) === normalizeUrl(process.env.DATABASE_URL)) {
  console.error('TEST_DATABASE_URL must point at a separate database from DATABASE_URL.');
  process.exit(1);
}

function normalizeUrl(url) {
  try {
    const parsed = new URL(url);
    return `${parsed.hostname}:${parsed.port}${parsed.pathname}`;
  } catch {
    return url;
  }
}

const migrated = spawnSync(
  process.execPath,
  [path.join(rootDir, 'scraper', 'scripts', 'prisma.mjs'), 'migrate', 'deploy'],
  {
    cwd: path.join(rootDir, 'scraper'),
    env: { ...process.env, DATABASE_URL: testUrl },
    stdio: 'inherit',
  },
);
if (migrated.error) {
  console.error(migrated.error.message);
  process.exit(1);
}
if (migrated.status !== 0) process.exit(migrated.status ?? 1);

const client = new pg.Client({ connectionString: testUrl });
await client.connect();
try {
  await client.query(`
    TRUNCATE TABLE chat_logs, index_batches, answer_observations, answers,
                    prompt_spreads, prompts, scrape_jobs
    RESTART IDENTITY CASCADE
  `);
} finally {
  await client.end();
}
console.log('test database migrated and truncated');
