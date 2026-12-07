-- A queue snapshot is now a heartbeat from one client sitting in the 1 vs 1
-- queue, so the API can count the divers it actually saw queueing. The game's
-- own "N divers searching" number is a server-side counter that keeps climbing,
-- so it is no longer stored.

ALTER TABLE "queue_snapshots" DROP COLUMN IF EXISTS "searching";
ALTER TABLE "queue_snapshots" ADD COLUMN IF NOT EXISTS "client_id" text;

CREATE INDEX IF NOT EXISTS "queue_snapshots_client_id_at_idx"
  ON "queue_snapshots" ("client_id", "at" DESC);
