# Krillion Answer Helper

A local answer index for [Krillion](https://playdaily.org/krillion): a patient scraper that
mirrors every prompt's answer bank, a small Express API that matches prompts to ranked
answers with honest confidence bands, and a Tampermonkey userscript that shows the answers
in-game, can auto-fill them on request and runs a chat bot in multiplayer rooms.

Three components share one PostgreSQL database:

```
krillion/
├── answerer/            Express API (plain JS, ESM) + userscript + tests
│   ├── src/             app, matcher, confidence, routes, chat bot
│   ├── test/            Vitest unit + API tests
│   └── tempermonkey.js  the Tampermonkey userscript
├── scraper/             TypeScript crawler with Prisma
│   ├── prisma/          authoritative schema + migrations
│   └── src/             deferred-rate HTTP client, crawl loop, CLI
├── DB/
│   └── krillion.sql     restorable dump (schema + data)
├── scripts/             database bootstrap + dump helpers
└── .env.example         every setting, documented
```

---

## 1. Requirements

| Tool | Version | Notes |
| --- | --- | --- |
| Node.js | 20 or newer | `node -v` |
| npm | 10 or newer | ships with Node |
| PostgreSQL | 16 or newer | a normal local install, already running as a service |

The API and scraper are configured from **one** file: `.env` at the repository root.
No Docker, no container runtime and no extra service manager are involved.
Neither component reads a secret from anywhere else.

---

## 2. Setup (Windows PowerShell)

```powershell
# 1. From the repository root
Copy-Item .env.example .env
#    Then edit .env: put your PostgreSQL password into DATABASE_URL and
#    TEST_DATABASE_URL. Both point at 127.0.0.1:5432 by default.

# 2. Make sure your PostgreSQL service is running
Get-Service postgresql-x64-18 | Select-Object Status     # must say "Running"

# 3. Create the two databases once (idempotent, safe to re-run)
npm run db:create

# 4. Install both workspaces
npm install

# npm 11 blocks dependency install scripts until they are approved. If the install
# warning mentions prisma/esbuild, run:
npm install-scripts approve @prisma/client prisma @prisma/engines esbuild
npm rebuild @prisma/client prisma @prisma/engines esbuild

# 5. Create the schema
npm run prisma:generate
npm run migrate

# 6. Start the API
npm run start              # http://127.0.0.1:3001
```

Check it:

```powershell
Invoke-RestMethod http://127.0.0.1:3001/health
```

Expected:

```json
{ "ok": true, "service": "krillion-answerer", "version": "1.0.0", "database": "up", "aiEnabled": false, "uptimeSeconds": 3 }
```

PostgreSQL is not installed by npm: the project talks to whatever server
`DATABASE_URL` points at. `npm run db:create` connects to that server's `postgres`
maintenance database and runs `CREATE DATABASE` only for names that do not exist yet.
Doing it by hand works too:

```powershell
psql -h 127.0.0.1 -U postgres -c "CREATE DATABASE krillion"
psql -h 127.0.0.1 -U postgres -c "CREATE DATABASE krillion_test"
```

The `pg_trgm` extension used by fuzzy matching is created by `npm run migrate`; a
superuser role (the default `postgres` user) is enough, no `postgresql.conf` edits.

### Restoring the shipped dump instead of crawling

`DB/krillion.sql` is a plain `pg_dump` of a real database (no owners, no privileges).
It is written by PostgreSQL 18 tooling and restores into 16+. The committed snapshot holds
**57 prompts and 2 845 answers** — a genuine but partial slice of the 2 494-prompt bank.
Run `npm run crawl` to extend it; the crawler resumes from whatever is already stored.

```powershell
# Windows PowerShell (plain-SQL dumps restore with psql, not pg_restore)
psql -h 127.0.0.1 -U postgres -d krillion -f .\DB\krillion.sql   # asks for the password
```

Afterwards run `npm run migrate` so Prisma agrees with the database, and
`npm run prisma:generate` if the client is stale.

---

## 3. Crawling the answer bank

The game answers `POST /api/krillion/deal` with a handful of prompts plus a one-time
ticket per prompt, and `GET /api/krillion/answers?prompt=<id>&ticket=<ticket>` with the
prompt's whole answer bank, ordered by tier. The scraper uses exactly those two
endpoints plus `/spread` for aggregate popularity.

```powershell
# How many prompts exist in total (no writes)
npm run count

# Index 150 prompts, giving up after 10 minutes
npm run crawl -- --limit=150 --minutes=10

# Full coverage in one go (it will take about an hour at the polite default pace)
npm run crawl -- --refresh-days=30

# What is already in the database
npm run stats
```

Behaviour worth knowing:

* **Politeness.** At most one request every `SCRAPER_MIN_INTERVAL_MS` (950 ms by default).
* **Throttling.** On `425 {"wait": 65000}` the scraper sleeps that long (plus jitter) and
  retries the same request; it never guesses a shorter wait.
* **Resumability.** Every prompt is upserted. Re-running `crawl` skips prompts indexed
  within `--refresh-days` (default 7; `0` means always re-index). Each run records a
  `scrape_jobs` row with its counters and last prompt id.
* **Failure isolation.** One bad prompt is logged and skipped; the crawl continues.
* **Ctrl+C** stops after the request in flight and still finalises the job row.

Re-generate the dump after a crawl:

```powershell
# PowerShell, no bash needed
pg_dump --dbname="postgresql://postgres@127.0.0.1:5432/krillion" `
  --no-owner --no-privileges --clean --if-exists --encoding=UTF8 --file=.\DB\krillion.sql
```

`npm run dump` does the same on Git Bash / macOS / Linux.

---

## 4. The userscript

1. Install Tampermonkey (or Violentmonkey) in your browser.
2. Open the dashboard → **Create a new script**, replace the template with
   `answerer/tempermonkey.js`, and save.
3. Visit `https://playdaily.org/krillion`. A panel appears in the top-right corner; drag it
   by its title bar.

What it does:

| Tab | Purpose |
| --- | --- |
| **Helper** | Detects the current prompt, looks it up (local index first, then the API), shows ranked answers with confidence badges. "Use" fills the answer box. |
| **Index** | Captures the current round's tickets and banks; "Harvest" deals fresh rounds at a slow pace; uploads everything to `POST /index`. |
| **Answers** | Searches the local IndexedDB index and the server's answer table. |
| **Divers** | Online directory: search every known diver, online-only filter, rating, W/L/D, ladder rank, last seen. "Sync leaderboard" imports the public top 100. |
| **1v1** | Rating range filter: a switch plus "accept above me" / "accept below me" sliders (0–800 Elo). A match outside the range is cancelled on the pre-start screen with the game's own "Leave before it starts" button. |
| **Chat** | Reads the room's real chat log and replies in the room chat bar, exactly like a player. Commands: `/p ans`, `/p say <text>`, `/p lang <language>`, `/p mute`, `/p unmute`, `/p stats`, `/p about`, `/p help` (alias prefix `/portik`). The `CHAT-BOT` switch is in the Chat tab. |
| **Settings** | API URL, optional `INDEX_TOKEN`, AUTO-MODE delay, minimum confidence, and optional CSS selectors. |

**AUTO-MODE** is the switch in the title bar. It is off by default. When on, the script
detects the prompt, picks the best answer at or above the minimum confidence, fills the
answer box and submits. Everything it does is a normal click/keystroke: no request forgery,
no hidden endpoints.

**Selectors.** Krillion's DOM is not a documented API, so the script tries a list of likely
prompt/answer selectors and falls back to matching the longest known prompt text on the page.
The live prompt is read from the game's own prompt card (`.kr-prompt`), which every mode
uses; in multiplayer rooms the prompt is also captured from the room's
`/api/krillion/rooms/lineup` polling. If the game changes its markup and detection stops
working, put the real selectors in **Settings** (prompt, answer input, submit button, chat
input). No code changes are needed.

**Storage.** Captured prompts live in IndexedDB (`krillion-helper`) so a reload keeps the
index. Uploads are queued there and flushed every 20 seconds while the API is reachable;
nothing is lost if the API is down.

---

## 5. API

Base URL `http://127.0.0.1:3001`, bound to loopback only. Cross-origin requests are only
accepted from `API_ALLOWED_ORIGIN` (default `https://playdaily.org`); other browser origins
get `403`. Requests without an `Origin` header (curl, scripts) are accepted because the
listener is local-only. The preflight also opts in to Chrome's Private Network Access
(`Access-Control-Allow-Private-Network: true`), without which an HTTPS page cannot POST to
a loopback listener at all — that failure looks like "Upload failed — is the local API
running?" even though `curl` and `GET /health` work.

| Method | Path | Purpose |
| --- | --- | --- |
| `GET` | `/health` | Liveness plus database reachability |
| `GET` | `/stats` | Prompt/answer counts, coverage, levels, tags, recent batches and jobs |
| `POST` | `/index` | Idempotent batch upload of prompts and answer banks |
| `GET` | `/helper/:promptId` | Ranked answers for one prompt id |
| `GET` | `/prompt-lookup?q=<text>` | Exact → equivalent → fuzzy → semantic prompt match with ranked answers |
| `GET` | `/answers/search?q=<text>` | Answer/prompt text search |
| `POST` | `/feedback` | Record `accepted` / `rejected` / `offered` outcomes |
| `POST` | `/ai-answer` | `503 ai_disabled` in v1 |
| `POST` | `/chat-log` | Store a chat line, return the bot reply |

### Examples

```powershell
# Look up a prompt by text
Invoke-RestMethod "http://127.0.0.1:3001/prompt-lookup?q=name%20a%20drink%20served%20in%20a%20can"

# Answers for a known prompt id
Invoke-RestMethod "http://127.0.0.1:3001/helper/2szb7ofmwr5x"

# Upload a batch (same shape the userscript sends)
$body = @{
  clientId = "manual"
  source   = "manual"
  prompts  = @(@{
    id      = "2szb7ofmwr5x"
    text    = "Name a candy or chocolate bar"
    level   = 1
    answers = @(@(0, "Snickers"), @(1, "KitKat"))
  })
} | ConvertTo-Json -Depth 6
Invoke-RestMethod -Method Post -Uri http://127.0.0.1:3001/index `
  -ContentType "application/json" -Body $body
```

Write routes accept an optional shared secret: set `INDEX_TOKEN` in `.env` and send
`X-Krillion-Token: <value>`. Leave it empty for plain local use.

```powershell
Invoke-RestMethod -Method Post -Uri http://127.0.0.1:3001/feedback `
  -Headers @{ "X-Krillion-Token" = "your-token" } -ContentType "application/json" `
  -Body '{"promptId":"2szb7ofmwr5x","answer":"Snickers","outcome":"accepted","points":10,"eventId":"manual-1"}'
```

---

## 6. Matching and confidence

**Normalization** (`text_norm`) is shared by both write paths: NFKD, accents/ligatures
folded, curly quotes unified, lowercased, punctuation removed, whitespace collapsed.
It is the matching key for prompts and answers.

**Four passes, in order:**

1. **Exact** — `text_norm = normalized query`. Similarity `1.0`.
2. **Equivalent** — one question can be asked behind any frame: "Name a …",
   "Name any one …", "What's an example of …", "What's one …",
   "Can you give me one example of …". The live bank is authored in one style
   (`Name a …` / `Name something …`), but the frame is stripped as a grammar rather
   than a list of phrasings: question words (`what` / `what's` / `which`), politeness
   (`can you`, `please`), requests (`name`, `give`, `list`, `tell`, `suggest`,
   `think of`, `come up with`, …), determiners (`a`, `an`, `any`, `one`, `some`,
   `something`, …) and `example`/`instance` + `of`/`for`, each optional and repeatable.
   The remaining subject is compared as a stemmed token set. Meaningful words that
   only look like frame words stay in it (`Name a type of bag` ≠ `Name a bag`). Equal
   non-empty subjects are the same question: similarity `1.0`, method `equivalent`,
   trusted exactly like an exact match — so AUTO answers it instead of leaving a
   capped fuzzy guess to be picked by hand.
3. **Fuzzy** — `pg_trgm` candidates (`%`, `LIKE` in both directions), scored with
   `0.5·trigram + 0.3·word_similarity + 0.2·token-set Jaccard`, accepted at `≥ 0.35`.
4. **Semantic** — a local, dependency-free pass: stop words, light stemming, a small
   synonym table, token overlap. Accepted at `≥ 0.4`, similarity capped at `0.55`.
   No embeddings and no AI are involved.

`cat` is `level:N` plus derived keyword tags (`drink`, `food`, `animal`, …). Nothing in
matching depends on it; it is for browsing and filtering.

**Answer confidence** is computed per answer:

```
0.45·similarity
+ 0.20·(value / 100)
+ 0.20·(confirmations / (confirmations + 3))
+ 0.15·verified
− 0.35·(contradictions / (contradictions + 3))
```

Bands: `high ≥ CONF_HIGH`, `medium ≥ CONF_MEDIUM`, `low ≥ CONF_LOW`, otherwise `none`
(defaults `0.75 / 0.55 / 0.35`, configurable in `.env`). The band is **the tool's own
confidence**, never the game's score. Two hard rules keep weak matches from looking strong:

* a **fuzzy** prompt match can never reach `high`;
* a **semantic** match can never reach `medium` or `high`;
* an **equivalent** match is trusted like an exact one: it is the same question
  behind a different frame, so its answers keep their real confidence.

Answers are also never marked "verified" just because the AI said so — AI is disabled in
this version.

**Verification** comes from the append-only `answer_observations` table:

* a `BANK` observation (the game's own answer list) verifies an answer;
* a player answer verifies after three `ACCEPTED` observations and more accepts than
  `REJECTED` ones.

`answers.confirmations`, `contradictions` and `verified` are recomputed from that log by
both the scraper and `POST /feedback`, so the learning loop stays auditable.

---

## 7. Database

Prisma is authoritative (`scraper/prisma/schema.prisma`). Migrations create `pg_trgm` and
the GIN trigram indexes.

| Table | Contents |
| --- | --- |
| `prompts` | `id` (game nanoid), text, `text_norm`, `cat`, level, timestamps |
| `answers` | PK `(prompt_id, text)`, `text_norm`, value, tier, confirmations, contradictions, verified |
| `answer_observations` | Append-only evidence: `BANK`, `ACCEPTED`, `REJECTED`, `MANUAL`, deduped |
| `prompt_spreads` | `{"10":322,…}` per prompt |
| `index_batches` | Idempotency ledger for `/index` uploads |
| `chat_logs` | Multiplayer chat lines and bot replies |
| `scrape_jobs` | Crawl runs: status, cursor, counters |

`prompts.text_norm` is indexed but deliberately **not unique**: the live prompt list
contains two different ids with the same wording, and both must be storable. Matching
handles the duplicates by scoring.

---

## 8. Tests

Tests use a **separate** database; `answerer/scripts/test-setup.mjs` refuses to run if
`TEST_DATABASE_URL` equals `DATABASE_URL`, then applies migrations and truncates the tables.

```powershell
# one-time: create the test database next to the dev one
npm run db:create

npm test
```

The 40 tests cover normalization, categories, confidence bands and caps, the
exact/fuzzy/semantic passes, idempotent uploads, feedback-driven verification, chat
commands (including a Mandarin reply and the invalid-language path), origin checks,
optional token auth, and validation/404 behaviour.

---

## 9. Configuration

Everything lives in `.env` (see `.env.example` for comments):

| Variable | Default | Meaning |
| --- | --- | --- |
| `DATABASE_URL` | local PostgreSQL on 5432 | Main database |
| `TEST_DATABASE_URL` | local PostgreSQL on 5432 | Tests only; truncated every run |
| `API_HOST` / `API_PORT` | `127.0.0.1` / `3001` | Listener |
| `API_ALLOWED_ORIGIN` | `https://playdaily.org` | Only accepted browser origin |
| `RATE_LIMIT_PER_MIN` | `300` | Per-IP requests/minute |
| `RATE_LIMIT_WRITE_PER_MIN` | `60` | Per-IP POSTs/minute |
| `INDEX_TOKEN` | empty | Optional shared secret for write routes |
| `CONF_HIGH` / `CONF_MEDIUM` / `CONF_LOW` | `.75/.55/.35` | Confidence bands |
| `KRION_API_BASE` | `https://playdaily.org` | Game origin for the scraper |
| `SCRAPER_MIN_INTERVAL_MS` | `950` | Request spacing |
| `SCRAPER_MAX_RETRIES` | `6` | 5xx/429 retries |
| `SCRAPER_MAX_WAIT_SECONDS` | `180` | Largest honoured throttle wait |
| `AI_ENABLED` | `false` | `/ai-answer` returns 503 while false |
| `ONLINE_WINDOW_MIN` | `10` | Minutes after the last sighting a diver still counts as online |
| `KRION_DUEL_BOARD_URL` | game leaderboard | Source read by `POST /players/board` |

`.env` is git-ignored. Never commit keys.

---

## 10. Limits, honesty and etiquette

* **This is not an official Krillion project.** Automated indexing, harvesting and
  auto-answering may violate playdaily.org's terms of service. The scraper is deliberately
  slow, obeys every throttle hint, and stops on Ctrl+C; that is a courtesy, not permission.
  Use it on your own account and at your own risk.
* **Undocumented endpoints can change.** `/deal`, `/answers`, `/spread` and `/answer` were
  reverse-engineered by observing the game. A field rename will break indexing until the
  client in `scraper/src/http.ts` is updated.
* **The userscript's DOM hooks are best-effort.** The API-independent parts (index, upload,
  chat logging) work from captured responses; AUTO-MODE and "Use" need to find the answer
  box, which can change with the game's UI. Configure selectors in Settings if needed.
  The detected prompt is the game's prompt card (`.kr-prompt`), otherwise the prompt the
  game last requested an answer bank or room lineup for; page headings are ignored, so the
  site title ("Krillion, But Endless - Krillion Unlimited") is never mistaken for a prompt.
  Rooms never request a solo deal or answer bank, so their prompts come from
  `/api/krillion/rooms/lineup` instead.
  The Helper tab also follows the prompt live: it re-detects when the page changes
  and on tab focus, so a new prompt appears without reloading the game tab.
  Answer-box detection skips chat, room/name and search fields, and AUTO only presses
  Enter on a field labelled as an answer box; otherwise set the answer and submit
  selectors in Settings.
* **Chat is multiplayer-only.** Solo Krillion has no chat, so the bot has nothing to listen
  to there. The bot reads the room's chat log in the page and types its replies into the
  visible chat input, just like a player; the `CHAT-BOT` switch in the Chat tab turns it off.
* **AI is intentionally absent.** `AI_ENABLED=true` makes `/ai-answer` return
  `501 ai_not_implemented` rather than pretending.
* **Chat translations are conversational, not certified.** Klingon and Krillish are
  approximations, Ido is adapted from Esperanto, Mandarin/Hindi are plain translations.

## 11. Troubleshooting

| Symptom | Fix |
| --- | --- |
| `npm install` warns about install scripts | `npm install-scripts approve @prisma/client prisma @prisma/engines esbuild`, then `npm rebuild` (see Setup) |
| `Can't reach database server` | `Get-Service postgresql-x64-18` must be `Running`; check host/port in `DATABASE_URL` |
| `password authentication failed for user "postgres"` | The password in `DATABASE_URL` is wrong. It is the one you chose when installing PostgreSQL; reset it with `psql -U postgres -c "ALTER USER postgres PASSWORD 'new'"` while connected as superuser |
| `database "krillion" does not exist` | Run `npm run db:create` (step 3 of Setup) |
| `extension pg_trgm does not exist` | `psql -d krillion -c "CREATE EXTENSION pg_trgm"`, or re-run `npm run migrate` |
| `pg_dump: command not found` | Add PostgreSQL's `bin` folder to `PATH` (for example `C:\Program Files\PostgreSQL\18\bin`) |
| API returns `403 origin not allowed` | Only `API_ALLOWED_ORIGIN` may call it from a browser; use curl/scripts or change the value |
| Userscript shows "API unreachable" | Is `npm run start` running? Did you change the port? Check Settings → Test API |
| AUTO-MODE says "answer box not found" | Set the answer input and submit selectors in Settings |
| "Detected prompt" stays empty in a room | Update the userscript (rooms use `.kr-prompt` and `/rooms/lineup` now) and reload the game tab |
| AUTO typed the answer into chat or a name box | Update the userscript (chat/name/room fields are ignored now); if it still happens, set the answer input selector |

---

## 12. Online divers directory and the 1 vs 1 range filter

The userscript now keeps a **presence directory** — every diver it can see in game, with the
stats the game publishes — and a search bar over all of them. It also adds a **1 vs 1 range
filter**: a switch and two sliders that cancel a match whose opponent is outside your Elo
range, before the first prompt starts.

### How "online" is determined

Krillion publishes no presence list, and no endpoint returns "everyone online". The game
itself only ever reveals these facts:

| Signal | Where it comes from | What it gives you |
| --- | --- | --- |
| Opponent | `/api/krillion/duel` match state and the `.kd-versus` screen | name, Elo, avatar |
| Room chat | `.kr-chat-log p.kr-chat-said` | speaker names |
| Queue count | heartbeats from helper clients sitting in the queue | how many tracked divers queue right now, never names |
| Ratings and records | `GET /api/krillion/duel/board` (public) | name, Elo, W/L/D, ladder rank |

The directory marks a diver **online** only when a client actually saw them within
`ONLINE_WINDOW_MIN` minutes (default 10). Leaderboard rows are imported as stats without
presence. A name first seen in chat has no Elo until a match or the leaderboard fills it in.

The queue count is the number of helper clients that sent a heartbeat in the last minute,
so it is a real (if partial) count of divers queueing. The game's own "N divers searching"
number is **not** used: it is a server-side counter that never stops climbing and can say
230 while far fewer divers are queued.

### Setup (the new tables)

```powershell
# from the repository root
npm run migrate            # creates players, player_sightings, queue_snapshots
npm run start              # restart the API after migrating
```

Open <http://127.0.0.1:3001> for the directory page and press **Sync leaderboard** once, so
the search bar has something to find immediately.

Update the userscript: open Tampermonkey, replace `answerer/tempermonkey.js` with the new
version (1.4.0), save, and reload a Krillion tab. Two tabs appear:

* **Divers** — search bar over every known diver, an "online only" switch, rating, W/L/D,
  ladder rank, last-seen age, and a **Sync leaderboard** button.
* **1v1** — the range filter.

### The 1 vs 1 range filter

1. Open the **1v1** tab and switch **RANGE FILTER** on.
2. Set **Accept above me** and **Accept below me** with the sliders (0–800 Elo, 25 steps).
   At 1,300 Elo with ±150 the preview reads `Accept 1150 - 1450 Elo`.
3. Queue normally. When a match is found, both ratings are on the pre-start screen.

Inside the range, nothing happens. Outside it, the script presses the game's own
**"Leave before it starts"** button once and reports why, for example
`Skipped Doe 1780: outside 1150-1450`. The game treats that as leaving before the start, so
no rating changes. Five seconds later the script presses the game's own **"Find a match"**
button in the 1 vs 1 lobby, so you are queued again without doing anything. If the lobby is
not back within a minute, or you switch modes, it gives up and says so in the panel. The
filter never acts after the first prompt has started, because by then leaving is a forfeit.

### Endpoints added

| Method | Path | Purpose |
| --- | --- | --- |
| `GET` | `/` | The local directory page |
| `GET` | `/players?q=&online=1&sort=smart&limit=25` | Search everyone; `online` means seen within the window |
| `GET` | `/players/online` | Same, forced to online only |
| `POST` | `/players/observe` | Batch sightings from the userscript (token-guarded when `INDEX_TOKEN` is set) |
| `POST` | `/players/board` | Import the public leaderboard, cached 10 minutes |

### What this cannot do

* It cannot list players who are online but never crossed your path. No public source for
  that exists; playing 1 vs 1 and sitting in rooms is what fills the directory.
* Presence means "seen by a client", so a diver can look online for up to the window after
  they leave, and someone idling in a room you never joined stays invisible.
* Cancelling matches to pick opponents is rating-shopping as far as other players are
  concerned. The game permits leaving before the start with no rating change, but the filter
  remains your responsibility under playdaily.org's terms.
