-- Fuzzy matching relies on pg_trgm. The extension is created by DB/init for
-- fresh Docker volumes, but an existing database needs it here as well.
CREATE EXTENSION IF NOT EXISTS pg_trgm;

CREATE INDEX IF NOT EXISTS prompts_text_norm_trgm_idx
  ON "prompts" USING gin ("text_norm" gin_trgm_ops);

CREATE INDEX IF NOT EXISTS answers_text_norm_trgm_idx
  ON "answers" USING gin ("text_norm" gin_trgm_ops);
