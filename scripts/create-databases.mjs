#!/usr/bin/env node
// Creates the databases named in DATABASE_URL and TEST_DATABASE_URL when they do
// not exist yet. It talks to the PostgreSQL server you already run, so no Docker
// and no extra tooling are involved. Safe to re-run.
import { existsSync } from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import pg from 'pg';
import { config as loadEnv } from 'dotenv';

const rootDir = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const envFile = path.join(rootDir, '.env');
if (existsSync(envFile)) loadEnv({ path: envFile });

const urls = [
  ['DATABASE_URL', process.env.DATABASE_URL],
  ['TEST_DATABASE_URL', process.env.TEST_DATABASE_URL],
];

let failed = false;

for (const [name, url] of urls) {
  if (!url) {
    console.error(`${name} is not set (copy .env.example to .env).`);
    failed = true;
  }
}

for (const [name, url] of failed ? [] : urls) {
  let dbName;
  let adminUrl;
  try {
    const target = new URL(url);
    dbName = decodeURIComponent(target.pathname.replace(/^\//, ''));
    // Connect to the maintenance database on the same server.
    adminUrl = new URL(url);
    adminUrl.pathname = '/postgres';
    adminUrl.searchParams.delete('schema');
    adminUrl.searchParams.delete('connection_limit');
  } catch {
    console.error(`${name}: not a valid PostgreSQL URL`);
    failed = true;
    continue;
  }

  if (!dbName) {
    console.error(`${name}: URL has no database name`);
    failed = true;
    continue;
  }

  const client = new pg.Client({ connectionString: adminUrl.toString() });
  try {
    await client.connect();
    const existing = await client.query('SELECT 1 FROM pg_database WHERE datname = $1', [dbName]);
    if (existing.rowCount > 0) {
      console.log(`${dbName}: already exists`);
    } else {
      await client.query(`CREATE DATABASE "${dbName.replace(/"/g, '""')}"`);
      console.log(`${dbName}: created`);
    }
  } catch (error) {
    console.error(`${dbName}: ${error.message}`);
    failed = true;
  } finally {
    await client.end().catch(() => {});
  }
}

process.exit(failed ? 1 : 0);
