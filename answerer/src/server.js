import { pathToFileURL } from 'node:url';
import { createApp } from './app.js';
import { config } from './config.js';
import { createDb } from './db.js';
import { createLogger } from './logger.js';

export async function startServer(overrides = {}) {
  const effective = { ...config, ...overrides };
  const logger = createLogger(effective.logLevel, { service: 'answerer' });
  const db = createDb(effective.databaseUrl, logger.child({ part: 'db' }));

  await db.query('SELECT 1 AS ok');
  const app = createApp({ db, config: effective, logger });

  const server = await new Promise((resolve, reject) => {
    const instance = app.listen(effective.port, effective.host, () => resolve(instance));
    instance.once('error', reject);
  });

  logger.info('answerer listening', {
    url: `http://${effective.host}:${effective.port}`,
    database: effective.databaseUrl.replace(/:\/\/[^@]+@/, '://***@'),
    allowedOrigin: effective.allowedOrigin,
    aiEnabled: effective.aiEnabled,
  });

  let closing = false;
  const shutdown = async (signal) => {
    if (closing) return;
    closing = true;
    logger.info('shutting down', { signal });
    await new Promise((resolve) => server.close(resolve));
    await db.close();
    logger.info('stopped');
    process.exit(0);
  };

  process.once('SIGINT', () => void shutdown('SIGINT'));
  process.once('SIGTERM', () => void shutdown('SIGTERM'));

  return { app, server, db };
}

const isMain = process.argv[1]
  ? import.meta.url === pathToFileURL(process.argv[1]).href
  : false;
if (isMain) {
  startServer().catch((error) => {
    console.error(error instanceof Error ? error.stack ?? error.message : String(error));
    process.exit(1);
  });
}
