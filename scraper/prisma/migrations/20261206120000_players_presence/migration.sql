-- Online diver directory: who was seen, when, and with which stats.
-- Presence is "observed by a client", never inferred from the leaderboard.

CREATE TABLE IF NOT EXISTS "players" (
  "key"           text PRIMARY KEY,
  "game_id"       uuid,
  "name"          text NOT NULL,
  "name_norm"     text NOT NULL,
  "look"          text,
  "rating"        integer,
  "peak"          integer,
  "wins"          integer NOT NULL DEFAULT 0,
  "losses"        integer NOT NULL DEFAULT 0,
  "draws"         integer NOT NULL DEFAULT 0,
  "rank"          integer,
  "source"        text NOT NULL DEFAULT 'duel',
  "sightings"     integer NOT NULL DEFAULT 0,
  "first_seen_at" timestamptz NOT NULL DEFAULT now(),
  "last_seen_at"  timestamptz,
  "board_seen_at" timestamptz,
  "updated_at"    timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS "players_name_norm_idx" ON "players" ("name_norm");
CREATE INDEX IF NOT EXISTS "players_game_id_idx" ON "players" ("game_id");
CREATE INDEX IF NOT EXISTS "players_last_seen_idx" ON "players" ("last_seen_at" DESC);
CREATE INDEX IF NOT EXISTS "players_rating_idx" ON "players" ("rating" DESC NULLS LAST);

CREATE TABLE IF NOT EXISTS "player_sightings" (
  "id"         bigserial PRIMARY KEY,
  "dedupe_key" text NOT NULL UNIQUE,
  "player_key" text NOT NULL,
  "name"       text NOT NULL,
  "name_norm"  text NOT NULL,
  "source"     text NOT NULL,
  "rating"     integer,
  "room_id"    text,
  "match_id"   text,
  "seen_at"    timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS "player_sightings_player_idx" ON "player_sightings" ("player_key", "seen_at" DESC);
CREATE INDEX IF NOT EXISTS "player_sightings_seen_idx" ON "player_sightings" ("seen_at" DESC);

CREATE TABLE IF NOT EXISTS "queue_snapshots" (
  "id"        bigserial PRIMARY KEY,
  "searching" integer NOT NULL,
  "at"        timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS "queue_snapshots_at_idx" ON "queue_snapshots" ("at" DESC);
