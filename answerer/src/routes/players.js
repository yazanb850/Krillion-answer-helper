import { Router } from 'express';
import { HttpError, badRequest } from '../errors.js';
import { normalize } from '../text.js';

const MAX_SIGHTINGS = 200;
const MAX_BOARD_ROWS = 500;
const BOARD_CACHE_MS = 10 * 60 * 1000;
// Three heartbeats' worth, so a throttled background tab still counts.
const QUEUE_WINDOW_SECONDS = 90;
const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
const SOURCE = /^[a-z-]{1,24}$/;
const CLIENT_ID = /^[A-Za-z0-9._:-]{6,64}$/;

/**
 * A player is one display name. Krillion shows a display name and nothing else
 * in rooms and across the versus screen, so the name is the only identifier
 * available for every player; the game's uuid is stored next to it and updated
 * whenever a client can see one.
 */
function keyFor(nameNorm) {
  return `name:${nameNorm}`;
}

function readName(raw, where) {
  if (typeof raw !== 'string') throw badRequest(`${where} must be a string`);
  const name = raw.replace(/\s+/g, ' ').trim();
  if (!name || name.length > 40) throw badRequest(`${where} must be 1..40 characters`);
  return name;
}

function readOptionalName(raw, where) {
  if (raw === undefined || raw === null || raw === '') return null;
  return readName(raw, where);
}

function readUuid(raw, where) {
  if (raw === undefined || raw === null || raw === '') return null;
  if (typeof raw !== 'string' || !UUID.test(raw)) throw badRequest(`${where} must be a uuid`);
  return raw.toLowerCase();
}

function readInt(raw, where, { min = 0, max = 1_000_000 } = {}) {
  if (raw === undefined || raw === null || raw === '') return null;
  const value = Number(raw);
  if (!Number.isFinite(value) || value < min || value > max) {
    throw badRequest(`${where} must be a number in ${min}..${max}`);
  }
  return Math.round(value);
}

function readSource(raw, where) {
  if (typeof raw !== 'string' || !SOURCE.test(raw)) throw badRequest(`${where} must match ${SOURCE}`);
  return raw;
}

/** A client id only groups queue heartbeats; an unusable one is ignored, not rejected. */
function readClientId(raw) {
  return typeof raw === 'string' && CLIENT_ID.test(raw) ? raw : null;
}

/** Sightings timestamp themselves; a wildly wrong clock is replaced with now(). */
function readSeenAt(raw) {
  const value = Number(raw);
  if (!Number.isFinite(value)) return new Date();
  const at = new Date(value);
  const now = Date.now();
  if (at.getTime() > now + 60_000 || at.getTime() < now - 30 * 60_000) return new Date();
  return at;
}

function parseSighting(raw, index) {
  if (!raw || typeof raw !== 'object') throw badRequest(`sightings[${index}] must be an object`);
  const name = readName(raw.name, `sightings[${index}].name`);
  const nameNorm = normalize(name);
  if (!nameNorm) throw badRequest(`sightings[${index}].name has no searchable characters`);
  return {
    key: keyFor(nameNorm),
    gameId: readUuid(raw.id ?? raw.gameId, `sightings[${index}].id`),
    name,
    nameNorm,
    look: readOptionalName(raw.look, `sightings[${index}].look`),
    rating: readInt(raw.rating, `sightings[${index}].rating`, { min: 0, max: 10_000 }),
    source: readSource(raw.source ?? 'duel', `sightings[${index}].source`),
    roomId: readOptionalName(raw.roomId, `sightings[${index}].roomId`),
    matchId: readUuid(raw.matchId, `sightings[${index}].matchId`),
    seenAt: readSeenAt(raw.at),
  };
}

async function upsertPlayer(client, player, { presence, board }) {
  await client.query(
    `INSERT INTO players
       (key, game_id, name, name_norm, look, rating, peak, wins, losses, draws, rank, source,
        sightings, first_seen_at, last_seen_at, board_seen_at, updated_at)
     VALUES ($1, $2, $3, $4, $5, $6, $6, $7, $8, $9, $10, $11, $12, now(), $13, $14, now())
     ON CONFLICT (key) DO UPDATE SET
       game_id = COALESCE(EXCLUDED.game_id, players.game_id),
       name = EXCLUDED.name,
       name_norm = EXCLUDED.name_norm,
       look = COALESCE(EXCLUDED.look, players.look),
       rating = COALESCE(EXCLUDED.rating, players.rating),
       peak = GREATEST(players.peak, EXCLUDED.peak),
       wins = COALESCE(EXCLUDED.wins, players.wins),
       losses = COALESCE(EXCLUDED.losses, players.losses),
       draws = COALESCE(EXCLUDED.draws, players.draws),
       rank = COALESCE(EXCLUDED.rank, players.rank),
       source = CASE WHEN EXCLUDED.sightings > 0 THEN EXCLUDED.source ELSE players.source END,
       sightings = players.sightings + EXCLUDED.sightings,
       last_seen_at = GREATEST(players.last_seen_at, EXCLUDED.last_seen_at),
       board_seen_at = GREATEST(players.board_seen_at, EXCLUDED.board_seen_at),
       updated_at = now()`,
    [
      player.key,
      player.gameId ?? null,
      player.name,
      player.nameNorm,
      player.look ?? null,
      player.rating ?? null,
      player.wins ?? null,
      player.losses ?? null,
      player.draws ?? null,
      player.rank ?? null,
      player.source,
      presence ? 1 : 0,
      presence ? player.seenAt : null,
      board ? new Date() : null,
    ],
  );
}

function sightingDedupe(player, minuteBucket) {
  return [player.source, player.key, player.matchId ?? '-', player.roomId ?? '-', minuteBucket].join(':');
}

function listPlayers({ db, config, forceOnline = false }) {
  return async (req, res) => {
    const rawQuery = typeof req.query.q === 'string' ? req.query.q : '';
    const pattern = rawQuery.trim() ? `%${normalize(rawQuery)}%` : null;
    const onlineOnly = forceOnline || req.query.online === '1' || req.query.online === 'true';
    const limitRaw = Number(req.query.limit);
    const limit = Number.isFinite(limitRaw) ? Math.min(Math.max(Math.round(limitRaw), 1), 100) : 25;
    const windowSeconds = config.onlineWindowSeconds;

    const orderBy =
      req.query.sort === 'rating'
        ? 'rating DESC NULLS LAST, name ASC'
        : req.query.sort === 'recent'
          ? 'last_seen_at DESC NULLS LAST, name ASC'
          : "(last_seen_at > now() - ($3::int * interval '1 second')) DESC, rating DESC NULLS LAST, name ASC";

    const players = await db.query(
      `SELECT key,
              game_id AS "gameId",
              name,
              rating,
              peak,
              wins,
              losses,
              draws,
              rank,
              source,
              sightings,
              last_seen_at AS "lastSeenAt",
              CASE
                WHEN last_seen_at IS NULL THEN NULL
                ELSE GREATEST(0, EXTRACT(EPOCH FROM (now() - last_seen_at))::int)
              END AS "lastSeenSeconds"
         FROM players
        WHERE ($1::text IS NULL OR name_norm LIKE $1)
          AND ($2::boolean IS FALSE OR last_seen_at > now() - ($3::int * interval '1 second'))
        ORDER BY ${orderBy}
        LIMIT $4`,
      [pattern, onlineOnly, windowSeconds, limit],
    );

    const counts = await db.query(
      `SELECT count(*)::int AS total,
              count(*) FILTER (
                WHERE last_seen_at > now() - ($1::int * interval '1 second')
              )::int AS online
         FROM players`,
      [windowSeconds],
    );

    // The game's own "N divers searching" counter is server-side and keeps
    // climbing (stale tickets are never cleaned up), so the queue size is the
    // number of helper clients that sent a heartbeat in the last minute. Each
    // one is a diver we actually saw sitting in the queue.
    const queue = await db.query(
      `SELECT count(DISTINCT client_id)::int AS clients
         FROM queue_snapshots
        WHERE client_id IS NOT NULL
          AND at > now() - ($1::int * interval '1 second')`,
      [QUEUE_WINDOW_SECONDS],
    );

    res.json({
      players: players.rows.map((row) => ({
        ...row,
        online: row.lastSeenSeconds !== null && row.lastSeenSeconds <= windowSeconds,
      })),
      total: counts.rows[0]?.total ?? 0,
      online: counts.rows[0]?.online ?? 0,
      onlineWindowSeconds: windowSeconds,
      queue: { clients: queue.rows[0]?.clients ?? 0, windowSeconds: QUEUE_WINDOW_SECONDS },
    });
  };
}

export function playersReadRoute({ db, config }) {
  const router = Router();
  router.get('/players', listPlayers({ db, config }));
  router.get('/players/online', listPlayers({ db, config, forceOnline: true }));
  return router;
}

let boardCache = { at: 0, count: 0 };
let boardInFlight = null;

export function playersWriteRoute({ db, config, logger }) {
  const router = Router();

  async function syncBoard() {
    const response = await fetch(config.boardUrl, {
      headers: {
        accept: 'application/json',
        'user-agent': config.boardUserAgent,
      },
      signal: AbortSignal.timeout(15_000),
    });
    if (!response.ok) throw new HttpError(502, `leaderboard returned ${response.status}`);
    const payload = await response.json().catch(() => null);
    const rows = Array.isArray(payload?.rows) ? payload.rows.slice(0, MAX_BOARD_ROWS) : [];

    const players = [];
    for (const [index, row] of rows.entries()) {
      if (!row || typeof row !== 'object') continue;
      try {
        const name = readName(row.name, `rows[${index}].name`);
        const nameNorm = normalize(name);
        if (!nameNorm) continue;
        players.push({
          key: keyFor(nameNorm),
          gameId: readUuid(row.id, `rows[${index}].id`),
          name,
          nameNorm,
          look: readOptionalName(row.look, `rows[${index}].look`),
          rating: readInt(row.rating, `rows[${index}].rating`, { min: 0, max: 10_000 }),
          wins: readInt(row.wins, `rows[${index}].wins`),
          losses: readInt(row.losses, `rows[${index}].losses`),
          draws: readInt(row.draws, `rows[${index}].draws`),
          rank: readInt(row.rank, `rows[${index}].rank`),
          source: 'board',
        });
      } catch (error) {
        logger.warn('leaderboard row skipped', { index, error: error.message });
      }
    }

    await db.transaction(async (client) => {
      for (const player of players) {
        await upsertPlayer(client, player, { presence: false, board: true });
      }
    });

    boardCache = { at: Date.now(), count: players.length };
    return players.length;
  }

  router.post('/players/observe', async (req, res) => {
    const body = req.body ?? {};
    if (!Array.isArray(body.sightings)) throw badRequest('sightings must be an array');
    if (body.sightings.length > MAX_SIGHTINGS) {
      throw badRequest(`sightings must contain at most ${MAX_SIGHTINGS} entries`);
    }

    // A client never reports itself: that would make the directory claim you are
    // online even when only your own tab is open.
    const selfNorm = typeof body.selfName === 'string' ? normalize(body.selfName) : '';
    const sightings = body.sightings
      .map((entry, index) => parseSighting(entry, index))
      .filter((sighting) => !selfNorm || sighting.nameNorm !== selfNorm);

    const clientId = readClientId(body.clientId);
    const queue = body.queue && typeof body.queue === 'object' ? body.queue : null;

    let recorded = 0;
    await db.transaction(async (client) => {
      for (const sighting of sightings) {
        await upsertPlayer(client, sighting, { presence: true, board: false });
        const minuteBucket = Math.floor(sighting.seenAt.getTime() / 60_000);
        const inserted = await client.query(
          `INSERT INTO player_sightings
             (dedupe_key, player_key, name, name_norm, source, rating, room_id, match_id, seen_at)
           VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9)
           ON CONFLICT (dedupe_key) DO NOTHING`,
          [
            sightingDedupe(sighting, minuteBucket),
            sighting.key,
            sighting.name,
            sighting.nameNorm,
            sighting.source,
            sighting.rating,
            sighting.roomId,
            sighting.matchId,
            sighting.seenAt,
          ],
        );
        recorded += inserted.rowCount ?? 0;
      }

      if (queue && clientId) {
        const at = queue.at ? readSeenAt(queue.at) : new Date();
        await client.query('INSERT INTO queue_snapshots (client_id, at) VALUES ($1, $2)', [clientId, at]);
      }
    });

    const queued = await db.query(
      `SELECT count(DISTINCT client_id)::int AS clients
         FROM queue_snapshots
        WHERE client_id IS NOT NULL
          AND at > now() - ($1::int * interval '1 second')`,
      [QUEUE_WINDOW_SECONDS],
    );

    res.status(201).json({
      ok: true,
      recorded,
      players: sightings.length,
      queueClients: queued.rows[0]?.clients ?? 0,
    });
  });

  router.post('/players/board', async (_req, res) => {
    if (Date.now() - boardCache.at < BOARD_CACHE_MS && boardCache.count > 0) {
      res.json({
        ok: true,
        cached: true,
        synced: boardCache.count,
        at: new Date(boardCache.at).toISOString(),
      });
      return;
    }

    if (!boardInFlight) {
      boardInFlight = syncBoard().finally(() => {
        boardInFlight = null;
      });
    }
    const synced = await boardInFlight;
    res.json({ ok: true, cached: false, synced, at: new Date(boardCache.at).toISOString() });
  });

  return router;
}
