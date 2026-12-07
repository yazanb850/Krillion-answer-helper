import type { PrismaClient } from '@prisma/client';
import type { KrillionClient } from './http.js';
import type { Logger } from './logger.js';
import { indexPromptBank } from './sync.js';

export interface CrawlOptions {
  /** Stop after indexing this many prompts in this run. */
  limitPrompts: number | null;
  /** Stop after this many minutes of wall clock time. */
  maxMinutes: number | null;
  /** Re-fetch banks for prompts indexed more recently than this. 0 = never skip. */
  refreshDays: number;
  mode: 'classic' | 'endless';
}

export interface CrawlSummary {
  deals: number;
  promptsSeen: number;
  promptsIndexed: number;
  promptsSkipped: number;
  spreadsRefreshed: number;
  answersIndexed: number;
  errors: number;
  stoppedBecause: 'limit' | 'time' | 'signal' | 'error';
}

export interface CrawlContext {
  prisma: PrismaClient;
  client: KrillionClient;
  logger: Logger;
  shouldStop: () => boolean;
}

const DAY_MS = 24 * 60 * 60 * 1000;

export async function crawl(ctx: CrawlContext, options: CrawlOptions): Promise<CrawlSummary> {
  const { prisma, client, logger } = ctx;
  const summary: CrawlSummary = {
    deals: 0,
    promptsSeen: 0,
    promptsIndexed: 0,
    promptsSkipped: 0,
    spreadsRefreshed: 0,
    answersIndexed: 0,
    errors: 0,
    stoppedBecause: 'limit',
  };

  const job = await prisma.scrapeJob.create({
    data: { kind: 'crawl', status: 'running', cursor: {}, stats: {} },
  });

  const deadline = options.maxMinutes ? Date.now() + options.maxMinutes * 60_000 : null;
  const cutoff = options.refreshDays > 0 ? new Date(Date.now() - options.refreshDays * DAY_MS) : null;

  let totalPromptBank: number | null = null;
  try {
    totalPromptBank = await client.promptCount();
    logger.info('prompt bank size', { totalPromptBank });
  } catch (error) {
    logger.warn('could not read total prompt count', {
      error: error instanceof Error ? error.message : String(error),
    });
  }

  try {
    while (true) {
      if (ctx.shouldStop()) {
        summary.stoppedBecause = 'signal';
        break;
      }
      if (options.limitPrompts !== null && summary.promptsIndexed >= options.limitPrompts) {
        summary.stoppedBecause = 'limit';
        break;
      }
      if (deadline !== null && Date.now() >= deadline) {
        summary.stoppedBecause = 'time';
        break;
      }

      const deal = await client.deal(options.mode);
      summary.deals += 1;
      const dealPrompts = deal.prompts;
      summary.promptsSeen += dealPrompts.length;
      const ids = dealPrompts.map((prompt) => prompt.id);

      const known = await prisma.prompt.findMany({
        where: { id: { in: ids } },
        select: { id: true, spread: { select: { fetchedAt: true } } },
      });
      const knownById = new Map(known.map((row) => [row.id, row]));

      // One spread call covers the whole deal; it is cheap and also refreshes
      // prompts we already have banks for.
      let counts: Record<string, Record<string, number>> = {};
      try {
        counts = await client.spread(ids);
      } catch (error) {
        logger.warn('spread refresh failed for deal', {
          deal: summary.deals,
          error: error instanceof Error ? error.message : String(error),
        });
      }
      if (Object.keys(counts).length > 0) {
        for (const [promptId, spread] of Object.entries(counts)) {
          if (!knownById.has(promptId)) continue; // will be written with the bank
          await prisma.promptSpread.upsert({
            where: { promptId },
            create: { promptId, counts: spread },
            update: { counts: spread, fetchedAt: new Date() },
          });
          summary.spreadsRefreshed += 1;
        }
      }

      for (const prompt of dealPrompts) {
        if (ctx.shouldStop()) {
          summary.stoppedBecause = 'signal';
          break;
        }
        if (options.limitPrompts !== null && summary.promptsIndexed >= options.limitPrompts) {
          summary.stoppedBecause = 'limit';
          break;
        }
        if (deadline !== null && Date.now() >= deadline) {
          summary.stoppedBecause = 'time';
          break;
        }

        const existing = knownById.get(prompt.id);
        const spread = counts[prompt.id] ?? null;
        if (existing && cutoff) {
          const fetchedAt = existing.spread?.fetchedAt ?? null;
          if (fetchedAt && fetchedAt > cutoff) {
            summary.promptsSkipped += 1;
            continue;
          }
        }

        const ticket = deal.tickets[prompt.id];
        if (!ticket) {
          logger.warn('deal had no ticket for prompt, skipping', { promptId: prompt.id });
          summary.promptsSkipped += 1;
          continue;
        }

        try {
          const bank = await client.answers(prompt.id, ticket);
          const result = await indexPromptBank(prisma, {
            prompt,
            bank: bank.answers,
            spread,
            source: 'scraper',
          });
          summary.promptsIndexed += 1;
          summary.answersIndexed += result.answers;
          logger.info('indexed prompt', {
            promptId: prompt.id,
            promptLevel: prompt.level ?? null,
            answers: result.answers,
            deal: summary.deals,
            promptsIndexed: summary.promptsIndexed,
            totalPromptBank,
          });
        } catch (error) {
          summary.errors += 1;
          logger.error('failed to index prompt', {
            promptId: prompt.id,
            error: error instanceof Error ? error.message : String(error),
          });
        }

        if (summary.promptsIndexed % 10 === 0) {
          await prisma.scrapeJob.update({
            where: { id: job.id },
            data: {
              cursor: {
                lastPromptId: prompt.id,
                lastDealAt: new Date().toISOString(),
                totalPromptBank,
              },
              stats: { ...summary },
            },
          });
        }
      }
    }
  } catch (error) {
    summary.stoppedBecause = 'error';
    await prisma.scrapeJob
      .update({
        where: { id: job.id },
        data: {
          status: 'failed',
          error: error instanceof Error ? error.message : String(error),
          stats: { ...summary },
          finishedAt: new Date(),
        },
      })
      .catch(() => undefined);
    throw error;
  }

  await prisma.scrapeJob.update({
    where: { id: job.id },
    data: {
      status: 'done',
      stats: { ...summary },
      finishedAt: new Date(),
    },
  });

  return summary;
}
