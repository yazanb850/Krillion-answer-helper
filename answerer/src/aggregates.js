/**
 * Recompute derived answer counters from the append-only observation log.
 * Bank observations verify an answer; player acceptances verify it only after
 * three confirmations and more accepts than rejections.
 */
export async function recomputeAnswerStats(db, promptId) {
  await db.query(
    `UPDATE answers a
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
          WHERE prompt_id = $1
          GROUP BY answer_norm
       ) s
      WHERE a.prompt_id = $1
        AND a.text_norm = s.answer_norm`,
    [promptId],
  );
}
