import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import { config } from '../src/config.js';
import { startServer } from '../src/server.js';

const testUrl = process.env.TEST_DATABASE_URL;
if (!testUrl) throw new Error('TEST_DATABASE_URL is required; run npm test (it prepares the test database).');
if (testUrl === config.databaseUrl) throw new Error('refusing to run API tests against DATABASE_URL');

let main;
let tokenServer;
let base;
let tokenBase;

async function call(path, init = {}) {
  const response = await fetch(`${base}${path}`, init);
  const text = await response.text();
  let body = null;
  try {
    body = text ? JSON.parse(text) : null;
  } catch {
    body = text;
  }
  return { status: response.status, body, headers: response.headers };
}

function post(path, payload, headers = {}) {
  return call(path, {
    method: 'POST',
    headers: { 'content-type': 'application/json', ...headers },
    body: typeof payload === 'string' ? payload : JSON.stringify(payload),
  });
}

const SEED = {
  clientId: 'vitest',
  source: 'test',
  prompts: [
    {
      id: 'p-drink',
      text: 'Name a drink served in a can',
      level: 2,
      answers: [
        [0, 'Soda'],
        [1, 'Beer'],
        [1, 'Juice'],
      ],
    },
    {
      id: 'p-candy',
      text: 'Name a candy or chocolate bar',
      level: 1,
      answers: ['KitKat', [0, 'Snickers']],
    },
    {
      id: 'p-bird',
      text: 'Name a bird that cannot fly',
      level: 2,
      answers: [
        [0, 'Penguin'],
        [1, 'Ostrich'],
      ],
    },
    {
      id: 'p-book',
      text: "Name something people put between a book's pages",
      level: 3,
      answers: [
        [0, 'Bookmark'],
        [1, 'Photo'],
      ],
    },
  ],
};

beforeAll(async () => {
  main = await startServer({ port: 0, databaseUrl: testUrl, logLevel: 'error' });
  base = `http://127.0.0.1:${main.server.address().port}`;

  tokenServer = await startServer({
    port: 0,
    databaseUrl: testUrl,
    logLevel: 'error',
    indexToken: 'test-token',
  });
  tokenBase = `http://127.0.0.1:${tokenServer.server.address().port}`;

  const seeded = await post('/index', SEED);
  expect([200, 201]).toContain(seeded.status);
});

afterAll(async () => {
  for (const instance of [main, tokenServer]) {
    if (!instance) continue;
    await new Promise((resolve) => instance.server.close(resolve));
    await instance.db.close();
  }
});

describe('health and stats', () => {
  it('reports the database as up', async () => {
    const { status, body } = await call('/health');
    expect(status).toBe(200);
    expect(body.ok).toBe(true);
    expect(body.database).toBe('up');
  });

  it('summarises the index', async () => {
    const { status, body } = await call('/stats');
    expect(status).toBe(200);
    expect(body.prompts).toBeGreaterThanOrEqual(3);
    expect(body.answers).toBeGreaterThanOrEqual(7);
    expect(Array.isArray(body.byLevel)).toBe(true);
  });
});

describe('POST /index', () => {
  it('is idempotent for the same payload', async () => {
    const again = await post('/index', SEED);
    expect(again.status).toBe(200);
    expect(again.body.duplicate).toBe(true);
    expect(again.body.prompts).toBe(0);
  });

  it('rejects malformed batches', async () => {
    expect((await post('/index', { prompts: [] })).status).toBe(400);
    expect((await post('/index', { prompts: [{ id: 'x' }] })).status).toBe(400);
    expect((await post('/index', { prompts: [{ id: 'a', text: 'x' }, { id: 'a', text: 'y' }] })).status).toBe(400);
  });
});

describe('prompt matching', () => {
  it('matches an exact prompt and ranks answers by confidence', async () => {
    const { status, body } = await call(`/prompt-lookup?q=${encodeURIComponent('name a drink served in a can')}`);
    expect(status).toBe(200);
    expect(body.matches.length).toBeGreaterThan(0);
    const top = body.matches[0];
    expect(top.promptId).toBe('p-drink');
    expect(top.method).toBe('exact');
    expect(top.similarity).toBe(1);
    expect(top.answers.length).toBe(3);
    expect(top.answers[0].score).toBeGreaterThanOrEqual(top.answers[1].score);
    expect(body.best.answer).toBeTruthy();
  });

  it('finds a near miss without claiming high confidence', async () => {
    const { status, body } = await call(`/prompt-lookup?q=${encodeURIComponent('name a drink served in a cn')}`);
    expect(status).toBe(200);
    const match = body.matches.find((entry) => entry.promptId === 'p-drink');
    expect(match).toBeTruthy();
    expect(match.method).not.toBe('exact');
    expect(match.similarity).toBeLessThan(1);
    for (const answer of match.answers) expect(answer.band).not.toBe('high');
  });

  it('treats a reworded prompt frame as the same question', async () => {
    const query = "What's an example of a bird that cannot fly";
    const { status, body } = await call(`/prompt-lookup?q=${encodeURIComponent(query)}`);
    expect(status).toBe(200);
    const match = body.matches.find((entry) => entry.promptId === 'p-bird');
    expect(match).toBeTruthy();
    expect(match.method).toBe('equivalent');
    expect(match.similarity).toBe(1);
    expect(body.best).toBeTruthy();
    expect(body.best.promptId).toBe('p-bird');
    expect(['medium', 'high']).toContain(body.best.band);
  });

  it('does not call a different subject equivalent', async () => {
    const query = "What's an example of a bird that cannot swim";
    const { body } = await call(`/prompt-lookup?q=${encodeURIComponent(query)}`);
    const match = body.matches.find((entry) => entry.promptId === 'p-bird');
    if (match) expect(match.method).not.toBe('equivalent');
  });

  it('finds a reworded prompt through the weaker passes', async () => {
    const { status, body } = await call(`/prompt-lookup?q=${encodeURIComponent('book pages between')}`);
    expect(status).toBe(200);
    const match = body.matches.find((entry) => entry.promptId === 'p-book');
    expect(match).toBeTruthy();
    expect(['fuzzy', 'semantic']).toContain(match.method);
  });

  it('returns no match for unrelated text', async () => {
    const { status, body } = await call(`/prompt-lookup?q=${encodeURIComponent('the orbital mechanics of pluto')}`);
    expect(status).toBe(200);
    expect(body.best).toBeNull();
  });

  it('requires a query', async () => {
    expect((await call('/prompt-lookup')).status).toBe(400);
    expect((await call('/prompt-lookup?q=%20%20')).status).toBe(400);
  });
});

describe('GET /helper/:promptId', () => {
  it('returns the ranked bank for a known prompt', async () => {
    const { status, body } = await call('/helper/p-drink');
    expect(status).toBe(200);
    expect(body.promptId).toBe('p-drink');
    expect(body.answers.map((answer) => answer.text)).toEqual(expect.arrayContaining(['Soda', 'Beer', 'Juice']));
    expect(['high', 'medium', 'low', 'none']).toContain(body.confidence);
  });

  it('404s for an unknown prompt', async () => {
    expect((await call('/helper/does-not-exist')).status).toBe(404);
  });
});

describe('GET /answers/search', () => {
  it('searches answers across prompts', async () => {
    const { status, body } = await call('/answers/search?q=soda');
    expect(status).toBe(200);
    expect(body.answers.length).toBeGreaterThan(0);
    expect(body.answers[0].text).toBe('Soda');
  });
});

describe('POST /feedback', () => {
  it('verifies an answer after three acceptances', async () => {
    for (const eventId of ['evt-1', 'evt-2', 'evt-3']) {
      const response = await post('/feedback', {
        promptId: 'p-drink',
        answer: 'Cola',
        outcome: 'accepted',
        points: 10,
        eventId,
      });
      expect(response.status).toBe(200);
    }
    const { body } = await call('/helper/p-drink');
    const cola = body.answers.find((answer) => answer.text === 'Cola');
    expect(cola).toBeTruthy();
    expect(cola.confirmations).toBe(3);
    expect(cola.verified).toBe(true);
  });

  it('rejects unknown prompts and bad outcomes', async () => {
    expect((await post('/feedback', { promptId: 'nope', answer: 'x', outcome: 'accepted' })).status).toBe(404);
    expect((await post('/feedback', { promptId: 'p-drink', answer: 'x', outcome: 'maybe' })).status).toBe(400);
  });
});

describe('POST /ai-answer', () => {
  it('stays disabled in v1', async () => {
    const { status, body } = await post('/ai-answer', { prompt: 'anything' });
    expect(status).toBe(503);
    expect(body.error).toBe('ai_disabled');
  });
});

describe('POST /chat-log', () => {
  it('answers /p help and switches language', async () => {
    const help = await post('/chat-log', { author: 'ana', text: '/p help', roomId: 'room-1' });
    expect(help.status).toBe(201);
    expect(help.body.reply).toContain('/p ans');

    const lang = await post('/chat-log', { author: 'ana', text: '/p lang mandarin', roomId: 'room-1' });
    expect(lang.status).toBe(201);
    expect(lang.body.language).toBe('mandarin');

    const answer = await post('/chat-log', {
      author: 'ana',
      text: '/portik ans name a drink served in a can',
      roomId: 'room-1',
    });
    expect(answer.status).toBe(201);
    expect(answer.body.reply).toContain('最佳答案');

    const invalid = await post('/chat-log', { author: 'ana', text: '/p lang klingonish', roomId: 'room-1' });
    expect(invalid.body.reply).toContain('可选');
  });

  it('mutes and unmutes replies', async () => {
    await post('/chat-log', { author: 'bo', text: '/p mute', roomId: 'room-2' });
    const muted = await post('/chat-log', { author: 'bo', text: '/p about', roomId: 'room-2' });
    expect(muted.body.reply).toBeNull();
    await post('/chat-log', { author: 'bo', text: '/p unmute', roomId: 'room-2' });
    const unmuted = await post('/chat-log', { author: 'bo', text: '/p about', roomId: 'room-2' });
    expect(unmuted.body.reply).toContain('Krillion Answer Helper');
  });

  it('stores ordinary chat without replying', async () => {
    const { status, body } = await post('/chat-log', { author: 'cy', text: 'gg' });
    expect(status).toBe(201);
    expect(body.reply).toBeNull();
    expect(body.isCommand).toBe(false);
  });

  it('validates input', async () => {
    expect((await post('/chat-log', { author: 'ana' })).status).toBe(400);
  });
});

describe('transport behaviour', () => {
  it('allows the Krillion origin and rejects others', async () => {
    const preflight = await call('/index', {
      method: 'OPTIONS',
      headers: { origin: 'https://playdaily.org', 'access-control-request-method': 'POST' },
    });
    expect(preflight.status).toBe(204);
    expect(preflight.headers.get('access-control-allow-origin')).toBe('https://playdaily.org');
    // Without this the browser blocks a cross-origin POST to a loopback API.
    expect(preflight.headers.get('access-control-allow-private-network')).toBe('true');

    const evil = await post(
      '/index',
      { prompts: [{ id: 'evil', text: 'nope' }] },
      { origin: 'https://evil.example' },
    );
    expect(evil.status).toBe(403);
  });

  it('rejects malformed JSON', async () => {
    expect((await post('/index', '{"prompts": [')).status).toBe(400);
  });

  it('404s unknown routes', async () => {
    expect((await call('/nope')).status).toBe(404);
  });
});

describe('optional token guard', () => {
  it('requires the shared secret on write routes', async () => {
    const payload = { prompts: [{ id: 'token-prompt', text: 'Name a test prompt', level: 1 }] };
    const missing = await fetch(`${tokenBase}/index`, {
      method: 'POST',
      headers: { 'content-type': 'application/json' },
      body: JSON.stringify(payload),
    });
    expect(missing.status).toBe(401);

    const wrong = await fetch(`${tokenBase}/index`, {
      method: 'POST',
      headers: { 'content-type': 'application/json', 'x-krillion-token': 'nope' },
      body: JSON.stringify(payload),
    });
    expect(wrong.status).toBe(401);

    const ok = await fetch(`${tokenBase}/index`, {
      method: 'POST',
      headers: { 'content-type': 'application/json', 'x-krillion-token': 'test-token' },
      body: JSON.stringify(payload),
    });
    expect([200, 201]).toContain(ok.status);
  });
});
