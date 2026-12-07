import { PrismaClient } from '@prisma/client';
import { config } from './config.js';
import { crawl } from './crawl.js';
import { KrillionClient } from './http.js';
import { createLogger } from './logger.js';

const USAGE = `Krillion scraper

Usage:
  npm run crawl -- [options]        Index answer banks via repeated deals
  npm run spread -- [--ids=a,b,c]   Refresh answer spread rows
  npm run count                     Ask the game how many prompts exist
  npm run stats                     Show what is already in the database

Crawl options:
  --limit=N            stop after indexing N prompts this run
  --minutes=N          stop after N minutes
  --refresh-days=N     re-index prompts older than N days (0 = always re-index)
  --mode=classic|endless
  --min-interval=MS    override SCRAPER_MIN_INTERVAL_MS

Every request obeys the server's 425 "wait" hint and is spaced out.`;

interface Flags {
  limit: number | null;
  minutes: number | null;
  refreshDays: number;
  mode: 'classic' | 'endless';
  minInterval: number | null;
  ids: string[] | null;
}

function parseFlags(argv: string[]): Flags {
  const flags: Flags = {
    limit: null,
    minutes: null,
    refreshDays: 7,
    mode: 'classic',
    minInterval: null,
    ids: null,
  };
  for (const arg of argv) {
    const match = /^--([a-z-]+)(?:=(.*))?$/.exec(arg);
    if (!match) throw new Error(`unrecognised argument "${arg}"`);
    const [, name, raw = ''] = match;
    switch (name) {
      case 'limit':
        flags.limit = Number.parseInt(raw, 10);
        if (!Number.isFinite(flags.limit) || flags.limit! <= 0) throw new Error('--limit must be positive');
        break;
      case 'minutes':
        flags.minutes = Number.parseFloat(raw);
        if (!Number.isFinite(flags.minutes) || flags.minutes! <= 0) throw new Error('--minutes must be positive');
        break;
      case 'refresh-days':
        flags.refreshDays = Number.parseInt(raw, 10);
        if (!Number.isFinite(flags.refreshDays) || flags.refreshDays < 0) {
          throw new Error('--refresh-days must be zero or positive');
        }
        break;
      case 'mode':
        if (raw !== 'classic' && raw !== 'endless') throw new Error('--mode must be classic or endless');
        flags.mode = raw;
        break;
      case 'min-interval':
        flags.minInterval = Number.parseInt(raw, 10);
        if (!Number.isFinite(flags.minInterval) || flags.minInterval! < 200) {
          throw new Error('--min-interval must be at least 200ms');
        }
        break;
      case 'ids':
        flags.ids = raw.split(',').map((id) => id.trim()).filter(Boolean);
        if (flags.ids.length === 0) throw new Error('--ids needs at least one id');
        break;
      default:
        throw new Error(`unknown flag --${name}`);
    }
  }
  return flags;
}

async function main(): Promise<void> {
  const [command = 'help', ...rest] = process.argv.slice(2);
  if (command === 'help' || command === '--help' || command === '-h') {
    console.log(USAGE);
    return;
  }

  const logger = createLogger(config.logLevel, { service: 'scraper' });
  const flags = parseFlags(rest);
  const client = new KrillionClient({
    baseUrl: config.apiBaseUrl,
    minIntervalMs: flags.minInterval ?? config.minIntervalMs,
    maxRetries: config.maxRetries,
    maxWaitSeconds: config.maxWaitSeconds,
    userAgent: config.userAgent,
    logger,
  });
  const prisma = new PrismaClient({ datasourceUrl: config.databaseUrl });

  let stopRequested = false;
  const onSignal = (signal: string) => {
    if (stopRequested) process.exit(1);
    stopRequested = true;
    logger.warn('stop requested, finishing the current request', { signal });
  };
  process.on('SIGINT', () => onSignal('SIGINT'));
  process.on('SIGTERM', () => onSignal('SIGTERM'));

  try {
    if (command === 'crawl') {
      const summary = await crawl(
        { prisma, client, logger, shouldStop: () => stopRequested },
        {
          limitPrompts: flags.limit,
          maxMinutes: flags.minutes,
          refreshDays: flags.refreshDays,
          mode: flags.mode,
        },
      );
      logger.info('crawl finished', { ...summary, upstream: client.counters });
      const coverage = await prisma.prompt.count({ where: { spread: { isNot: null } } });
      const total = await prisma.prompt.count();
      logger.info('coverage', { promptsWithSpread: coverage, promptsKnown: total });
      return;
    }

    if (command === 'spread') {
      const ids =
        flags.ids ??
        (
          await prisma.prompt.findMany({
            where: { spread: null },
            select: { id: true },
            take: 100,
          })
        ).map((row) => row.id);
      if (ids.length === 0) {
        logger.info('nothing to refresh');
        return;
      }
      const counts = await client.spread(ids);
      let updated = 0;
      for (const [promptId, spread] of Object.entries(counts)) {
        const exists = await prisma.prompt.findUnique({ where: { id: promptId }, select: { id: true } });
        if (!exists) continue;
        await prisma.promptSpread.upsert({
          where: { promptId },
          create: { promptId, counts: spread },
          update: { counts: spread, fetchedAt: new Date() },
        });
        updated += 1;
      }
      logger.info('spread refreshed', { requested: ids.length, updated, upstream: client.counters });
      return;
    }

    if (command === 'count') {
      const count = await client.promptCount();
      console.log(JSON.stringify({ promptBankSize: count }));
      return;
    }

    if (command === 'stats') {
      const [prompts, answers, verified, withSpread, observations, jobs] = await Promise.all([
        prisma.prompt.count(),
        prisma.answer.count(),
        prisma.answer.count({ where: { verified: true } }),
        prisma.prompt.count({ where: { spread: { isNot: null } } }),
        prisma.answerObservation.count(),
        prisma.scrapeJob.findMany({ orderBy: { startedAt: 'desc' }, take: 5 }),
      ]);
      console.log(
        JSON.stringify(
          { prompts, answers, verifiedAnswers: verified, promptsWithSpread: withSpread, observations, recentJobs: jobs },
          null,
          2,
        ),
      );
      return;
    }

    throw new Error(`unknown command "${command}"`);
  } finally {
    await prisma.$disconnect();
  }
}

main().catch((error: unknown) => {
  console.error(error instanceof Error ? error.stack ?? error.message : String(error));
  process.exit(1);
});
