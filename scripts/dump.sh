#!/usr/bin/env bash
# Produce DB/krillion.sql from the live database.
# Requires pg_dump on PATH (PostgreSQL 16+).
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

if [[ -f .env ]]; then
  # shellcheck disable=SC1091
  set -a; . ./.env; set +a
fi

: "${DATABASE_URL:?DATABASE_URL is not set (copy .env.example to .env)}"

OUT="DB/krillion.sql"
TMP="$(mktemp "${TMPDIR:-/tmp}/krillion-XXXXXX.sql")"

pg_dump \
  --dbname="$DATABASE_URL" \
  --no-owner \
  --no-privileges \
  --clean \
  --if-exists \
  --format=plain \
  --encoding=UTF8 \
  --file="$TMP"

mv "$TMP" "$OUT"
echo "wrote $OUT ($(wc -c < "$OUT") bytes)"
