#!/usr/bin/env node
// Runs the Prisma CLI with the repository-root .env loaded, because Prisma only
// looks for .env next to the schema or in the current working directory.
import { spawnSync } from 'node:child_process';
import { existsSync } from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { config as loadEnv } from 'dotenv';

const scriptDir = path.dirname(fileURLToPath(import.meta.url));
const scraperDir = path.resolve(scriptDir, '..');
const rootDir = path.resolve(scraperDir, '..');

const envFile = path.join(rootDir, '.env');
if (existsSync(envFile)) loadEnv({ path: envFile });

const localCli = path.join(rootDir, 'node_modules', 'prisma', 'build', 'index.js');
const args = process.argv.slice(2);
const result = existsSync(localCli)
  ? spawnSync(process.execPath, [localCli, ...args], {
      stdio: 'inherit',
      cwd: scraperDir,
      env: process.env,
    })
  : spawnSync('npx', ['--no-install', 'prisma', ...args], {
      stdio: 'inherit',
      cwd: scraperDir,
      env: process.env,
      shell: process.platform === 'win32',
    });

if (result.error) {
  console.error(result.error.message);
  process.exit(1);
}
process.exit(result.status ?? 1);
