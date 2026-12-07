import pg from 'pg';
import { createLogger } from './logger.js';

const { Pool } = pg;

export function createDb(connectionString, logger, { max = 10 } = {}) {
  const pool = new Pool({
    connectionString,
    max,
    idleTimeoutMillis: 30_000,
    connectionTimeoutMillis: 5_000,
    application_name: 'krillion-answerer',
  });

  pool.on('error', (error) => {
    logger.error('idle postgres client failed', { error: error.message });
  });

  return {
    pool,
    async query(text, params) {
      const started = process.hrtime.bigint();
      try {
        const result = await pool.query(text, params);
        const ms = Number(process.hrtime.bigint() - started) / 1e6;
        if (ms > 250) logger.warn('slow query', { ms: Math.round(ms), text: text.slice(0, 160) });
        return result;
      } catch (error) {
        logger.error('query failed', { error: error.message, text: text.slice(0, 160) });
        throw error;
      }
    },
    async transaction(fn) {
      const client = await pool.connect();
      try {
        await client.query('BEGIN');
        const result = await fn(client);
        await client.query('COMMIT');
        return result;
      } catch (error) {
        await client.query('ROLLBACK').catch(() => undefined);
        throw error;
      } finally {
        client.release();
      }
    },
    async close() {
      await pool.end();
    },
  };
}

export async function createDbFromConfig(config) {
  const logger = createLogger(config.logLevel, { service: 'answerer', part: 'db' });
  return createDb(config.databaseUrl, logger);
}
