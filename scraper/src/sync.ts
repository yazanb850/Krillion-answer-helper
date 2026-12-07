import type { PrismaClient } from '@prisma/client';
import { buildCategory, normalize, pointsForTier } from './text.js';

export interface PromptInput {
  id: string;
  text: string;
  level?: number | null;
}

export interface IndexArgs {
  prompt: PromptInput;
  bank: Array<[number, string]>;
  spread?: Record<string, number> | null;
  source: string;
}

interface BankRow {
  tier: number;
  text: string;
  norm: string;
  points: number;
}

/**
 * Upsert one prompt, its answer bank, the bank observations and optionally the
 * spread. Idempotent: bank observations are keyed by
 * `bank:<promptId>:<tier>:<normalized answer>`, so re-running the same deal
 * never inflates confirmation counts.
 */
export async function indexPromptBank(
  prisma: PrismaClient,
  args: IndexArgs,
): Promise<{ answers: number }> {
  const id = args.prompt.id.trim();
  const text = args.prompt.text.trim();
  const textNorm = normalize(text);
  if (!id || !textNorm) throw new Error('cannot index a prompt without id and text');

  const level =
    typeof args.prompt.level === 'number' && Number.isFinite(args.prompt.level)
      ? args.prompt.level
      : null;
  const cat = buildCategory(text, level);

  const rows: BankRow[] = args.bank
    .filter(
      (entry): entry is [number, string] =>
        Array.isArray(entry) &&
        entry.length >= 2 &&
        typeof entry[0] === 'number' &&
        typeof entry[1] === 'string',
    )
    .map(([tier, answerText]) => {
      const clean = answerText.trim();
      const safeTier = Math.max(0, Math.min(5, Math.trunc(tier)));
      return {
        tier: safeTier,
        text: clean,
        norm: normalize(clean),
        points: pointsForTier(safeTier),
      };
    })
    .filter((row) => row.text !== '' && row.norm !== '');

  // The same normalized answer can appear twice (cosmetic variants); keep the
  // higher-value row so aggregates and matching stay unambiguous.
  const byNorm = new Map<string, BankRow>();
  for (const row of rows) {
    const existing = byNorm.get(row.norm);
    if (!existing || row.points > existing.points) byNorm.set(row.norm, row);
  }
  const unique = [...byNorm.values()];

  await prisma.$transaction(
    async (tx) => {
      await tx.prompt.upsert({
        where: { id },
        create: { id, text, textNorm, cat, level, dealSeen: 1 },
        update: {
          text,
          textNorm,
          cat,
          level,
          dealSeen: { increment: 1 },
          lastSeenAt: new Date(),
        },
      });

      if (unique.length > 0) {
        await tx.answerObservation.createMany({
          data: unique.map((row) => ({
            dedupeKey: `bank:${id}:${row.tier}:${row.norm}`,
            promptId: id,
            answerText: row.text,
            answerNorm: row.norm,
            kind: 'BANK' as const,
            tier: row.tier,
            points: row.points,
            source: args.source,
          })),
          skipDuplicates: true,
        });

        const payload = JSON.stringify(
          unique.map((row) => ({
            text: row.text,
            norm: row.norm,
            value: row.points,
            tier: row.tier,
          })),
        );

        await tx.$executeRaw`
          INSERT INTO answers (prompt_id, text, text_norm, value, tier, updated_at)
          SELECT ${id}::text, x.text, x.norm, x.value, x.tier, now()
          FROM jsonb_to_recordset(${payload}::jsonb)
            AS x(text text, norm text, value integer, tier integer)
          ON CONFLICT (prompt_id, text) DO UPDATE
            SET value = EXCLUDED.value,
                tier = EXCLUDED.tier,
                text_norm = EXCLUDED.text_norm,
                updated_at = now()
        `;
      }

      if (args.spread && Object.keys(args.spread).length > 0) {
        const fetchedAt = new Date();
        await tx.promptSpread.upsert({
          where: { promptId: id },
          create: { promptId: id, counts: args.spread, fetchedAt },
          update: { counts: args.spread, fetchedAt },
        });
      }
    },
    { timeout: 30_000, maxWait: 10_000 },
  );

  await recomputeAnswerStats(prisma, id);
  return { answers: unique.length };
}

/**
 * Recompute confirmations / contradictions / verified / value from the
 * append-only observation log. Bank observations verify an answer; player
 * acceptances verify it only after three confirmations and more accepts than
 * rejections.
 */
export async function recomputeAnswerStats(prisma: PrismaClient, promptId: string): Promise<void> {
  await prisma.$executeRaw`
    UPDATE answers a
    SET confirmations = COALESCE(s.b, 0) + COALESCE(s.c, 0),
        contradictions = COALESCE(s.d, 0),
        value = GREATEST(a.value, COALESCE(s.max_accepted, 0)),
        verified = (COALESCE(s.b, 0) > 0 OR COALESCE(s.c, 0) >= 3)
                   AND COALESCE(s.d, 0) < COALESCE(s.c, 0) + COALESCE(s.b, 0),
        updated_at = now()
    FROM (
      SELECT answer_norm,
             count(*) FILTER (WHERE kind = 'BANK') AS b,
             count(*) FILTER (WHERE kind = 'ACCEPTED') AS c,
             count(*) FILTER (WHERE kind = 'REJECTED') AS d,
             max(points) FILTER (WHERE kind = 'ACCEPTED') AS max_accepted
      FROM answer_observations
      WHERE prompt_id = ${promptId}
      GROUP BY answer_norm
    ) s
    WHERE a.prompt_id = ${promptId}
      AND a.text_norm = s.answer_norm
  `;
}
