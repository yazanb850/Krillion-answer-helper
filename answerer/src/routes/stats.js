import { Router } from 'express';

export function statsRoute({ db }) {
  const router = Router();

  router.get('/stats', async (_req, res) => {
    const [totals, byLevel, topTags, recentBatches, recentJobs] = await Promise.all([
      db.query(`
        SELECT
          (SELECT count(*)::int FROM prompts) AS prompts,
          (SELECT count(*)::int FROM answers) AS answers,
          (SELECT count(*)::int FROM answers WHERE verified) AS verified_answers,
          (SELECT count(*)::int FROM prompt_spreads) AS prompts_with_spread,
          (SELECT count(*)::int FROM answer_observations) AS observations
      `),
      db.query(`
        SELECT level, count(*)::int AS prompts
          FROM prompts WHERE level IS NOT NULL
         GROUP BY level ORDER BY level
      `),
      db.query(`
        SELECT token, count(*)::int AS prompts
          FROM prompts, unnest(string_to_array(cat, ' ')) AS token
         WHERE token LIKE '%'
           AND token NOT LIKE 'level:%'
         GROUP BY token ORDER BY prompts DESC, token LIMIT 10
      `),
      db.query(`
        SELECT id, client_id, source, prompt_count, answer_count, created_at
          FROM index_batches ORDER BY created_at DESC LIMIT 5
      `),
      db.query(`
        SELECT id, kind, status, started_at, finished_at, stats
          FROM scrape_jobs ORDER BY started_at DESC LIMIT 5
      `),
    ]);

    res.json({
      ...totals.rows[0],
      byLevel: byLevel.rows,
      topTags: topTags.rows,
      recentBatches: recentBatches.rows,
      recentJobs: recentJobs.rows,
    });
  });

  return router;
}
