// ==UserScript==
// @name         Krillion Answer Helper
// @namespace    https://playdaily.org/krillion
// @version      1.4.0
// @description  Local answer index, AUTO-MODE, online divers directory and 1 vs 1 range filter with auto-requeue for Krillion
// @author       Krillion indexer
// @match        https://playdaily.org/krillion*
// @grant        GM_xmlhttpRequest
// @grant        unsafeWindow
// @connect      127.0.0.1
// @connect      localhost
// @run-at       document-idle
// @noframes
// ==/UserScript==

/* global GM_xmlhttpRequest, unsafeWindow */
(function krillionAnswerHelper() {
  'use strict';

  // ---------------------------------------------------------------------------
  // Configuration and state
  // ---------------------------------------------------------------------------
  const SETTINGS_KEY = 'krillion.helper.settings.v1';
  const CLIENT_KEY = 'krillion.helper.clientId';
  const DB_NAME = 'krillion-helper';
  const DB_VERSION = 1;
  const BAND_ORDER = { high: 3, medium: 2, low: 1, none: 0 };

  const DEFAULT_SETTINGS = {
    apiBase: 'http://127.0.0.1:3001',
    indexToken: '',
    autoMode: false,
    autoDelayMs: 1400,
    minBand: 'medium',
    harvestDelayMs: 1100,
    chatBot: false,
    promptSelector: '',
    answerInputSelector: '',
    submitSelector: '',
    chatInputSelector: '',
    rangeFilter: false,
    rangeAbove: 150,
    rangeBelow: 150,
  };

  const settings = loadSettings();
  const state = {
    prompts: new Map(), // id -> { id, text, level, answers: [[tier, text]] }
    currentPrompt: null,
    currentPromptId: null,
    currentPromptAt: 0,
    lastAutoPromptId: null,
    lastAutoAt: 0,
    promptCheckTimer: null,
    deal: null,
    pendingCount: 0,
    harvesting: false,
    muted: false,
    panel: null,
    tab: 'helper',
    selfName: '',
    lastMyRating: null,
    inQueue: false,
    queueClients: null,
    requeueAt: 0,
    duelDom: null,
    rangeCancelledKey: null,
    rangeDecision: null,
    sightings: new Map(),
    lastSightingFlushAt: 0,
  };

  const els = {};
  let dbPromise = null;

  function loadSettings() {
    try {
      const raw = localStorage.getItem(SETTINGS_KEY);
      return { ...DEFAULT_SETTINGS, ...(raw ? JSON.parse(raw) : {}) };
    } catch {
      return { ...DEFAULT_SETTINGS };
    }
  }

  function saveSettings() {
    localStorage.setItem(SETTINGS_KEY, JSON.stringify(settings));
  }

  function clientId() {
    let id = localStorage.getItem(CLIENT_KEY);
    if (!id) {
      id = `tm-${Math.random().toString(36).slice(2, 10)}${Date.now().toString(36)}`;
      localStorage.setItem(CLIENT_KEY, id);
    }
    return id;
  }

  // ---------------------------------------------------------------------------
  // Small helpers
  // ---------------------------------------------------------------------------
  const sleep = (ms) => new Promise((resolve) => setTimeout(resolve, ms));

  function normalize(text) {
    return String(text || '')
      .normalize('NFKD')
      .replace(/[\u0300-\u036f]/g, '')
      .replace(/[\u2018\u2019]/g, "'")
      .replace(/[\u201c\u201d]/g, '"')
      .toLowerCase()
      .replace(/[^a-z0-9']+/g, ' ')
      .replace(/'/g, '')
      .replace(/\s+/g, ' ')
      .trim();
  }

  function pointForTier(tier) {
    return [10, 15, 30, 60, 85, 100][Math.min(Math.max(tier, 0), 5)];
  }

  function bandAtLeast(band, minimum) {
    return (BAND_ORDER[band] ?? 0) >= (BAND_ORDER[minimum] ?? 0);
  }

  function log(...args) {
    console.log('%c[Krillion Helper]', 'color:#39d353', ...args);
  }

  function warn(...args) {
    console.warn('[Krillion Helper]', ...args);
  }

  // ---------------------------------------------------------------------------
  // IndexedDB
  // ---------------------------------------------------------------------------
  function openDb() {
    if (dbPromise) return dbPromise;
    dbPromise = new Promise((resolve, reject) => {
      const request = indexedDB.open(DB_NAME, DB_VERSION);
      request.onupgradeneeded = () => {
        const db = request.result;
        if (!db.objectStoreNames.contains('prompts')) db.createObjectStore('prompts', { keyPath: 'id' });
        if (!db.objectStoreNames.contains('pending')) db.createObjectStore('pending', { keyPath: 'key' });
      };
      request.onsuccess = () => resolve(request.result);
      request.onerror = () => reject(request.error);
    });
    return dbPromise;
  }

  async function idbPut(storeName, value) {
    const db = await openDb();
    return new Promise((resolve, reject) => {
      const tx = db.transaction(storeName, 'readwrite');
      tx.objectStore(storeName).put(value);
      tx.oncomplete = () => resolve(value);
      tx.onerror = () => reject(tx.error);
    });
  }

  async function idbDelete(storeName, key) {
    const db = await openDb();
    return new Promise((resolve, reject) => {
      const tx = db.transaction(storeName, 'readwrite');
      tx.objectStore(storeName).delete(key);
      tx.oncomplete = () => resolve();
      tx.onerror = () => reject(tx.error);
    });
  }

  async function idbAll(storeName) {
    const db = await openDb();
    return new Promise((resolve, reject) => {
      const tx = db.transaction(storeName, 'readonly');
      const request = tx.objectStore(storeName).getAll();
      request.onsuccess = () => resolve(request.result);
      request.onerror = () => reject(request.error);
    });
  }

  async function idbClear(storeName) {
    const db = await openDb();
    return new Promise((resolve, reject) => {
      const tx = db.transaction(storeName, 'readwrite');
      tx.objectStore(storeName).clear();
      tx.oncomplete = () => resolve();
      tx.onerror = () => reject(tx.error);
    });
  }

  async function loadLocalPrompts() {
    const rows = await idbAll('prompts');
    state.prompts = new Map(rows.map((row) => [row.id, row]));
    return rows.length;
  }

  async function refreshPendingCount() {
    const rows = await idbAll('pending');
    state.pendingCount = rows.length;
    if (els.helperCount) {
      els.helperCount.textContent = `${state.prompts.size} prompts in the local index · ${state.pendingCount} waiting to upload`;
    }
    if (els.indexCount) els.indexCount.textContent = `${state.pendingCount} waiting to upload`;
    renderStatus();
  }

  // ---------------------------------------------------------------------------
  // HTTP: local API (with GM_xmlhttpRequest fallback) and game API
  // ---------------------------------------------------------------------------
  function apiUrl(path) {
    return `${settings.apiBase.replace(/\/+$/, '')}${path}`;
  }

  function gmRequest({ url, method, headers, data, timeoutMs = 20_000 }) {
    return new Promise((resolve, reject) => {
      if (typeof GM_xmlhttpRequest !== 'function') {
        reject(new Error('GM_xmlhttpRequest unavailable'));
        return;
      }
      GM_xmlhttpRequest({
        url,
        method,
        headers,
        data,
        timeout: timeoutMs,
        onload: (response) => {
          if (response.status >= 200 && response.status < 300) {
            try {
              resolve(response.responseText ? JSON.parse(response.responseText) : null);
            } catch (error) {
              reject(new Error('invalid JSON from local API'));
            }
          } else {
            reject(new Error(`local API ${response.status}: ${String(response.responseText).slice(0, 160)}`));
          }
        },
        onerror: () => reject(new Error('local API unreachable')),
        ontimeout: () => reject(new Error('local API timed out')),
      });
    });
  }

  async function api(path, { method = 'GET', body, timeoutMs = 20_000 } = {}) {
    const url = apiUrl(path);
    const headers = { accept: 'application/json' };
    if (body !== undefined) headers['content-type'] = 'application/json';
    if (settings.indexToken) headers['x-krillion-token'] = settings.indexToken;
    const payload = body === undefined ? undefined : JSON.stringify(body);

    const controller = new AbortController();
    const timer = setTimeout(() => controller.abort(), timeoutMs);
    try {
      const response = await fetch(url, { method, headers, body: payload, signal: controller.signal });
      const text = await response.text();
      if (!response.ok) throw new Error(`API ${response.status}: ${text.slice(0, 160)}`);
      return text ? JSON.parse(text) : null;
    } catch (error) {
      // The manager's request API bypasses the page's CSP and CORS rules.
      if (typeof GM_xmlhttpRequest === 'function') {
        return gmRequest({ url, method, headers, data: payload, timeoutMs });
      }
      throw error;
    } finally {
      clearTimeout(timer);
    }
  }

  async function gameFetch(path, { method = 'GET', body } = {}) {
    for (let attempt = 0; attempt < 8; attempt += 1) {
      const response = await fetch(path, {
        method,
        headers: {
          accept: 'application/json',
          ...(body === undefined ? {} : { 'content-type': 'application/json' }),
        },
        body: body === undefined ? undefined : JSON.stringify(body),
        credentials: 'same-origin',
      });
      if (response.status === 425) {
        const hint = await response.json().catch(() => ({ wait: 65_000 }));
        const waitMs = Math.min(Number(hint.wait) || 65_000, 120_000);
        setStatus(`Throttled — waiting ${Math.round(waitMs / 1000)}s`);
        await sleep(waitMs + 800);
        continue;
      }
      if (!response.ok) throw new Error(`game API ${response.status}`);
      return response.json();
    }
    throw new Error('throttled too many times');
  }

  // ---------------------------------------------------------------------------
  // Indexing: capture what the game already loads, store it, upload it
  // ---------------------------------------------------------------------------
  async function storeBank({ id, text, level }, answers) {
    if (!id || !text || !Array.isArray(answers) || answers.length === 0) return;
    const cleaned = answers
      .filter((entry) => Array.isArray(entry) && typeof entry[1] === 'string')
      .map(([tier, answer]) => [Number(tier) || 0, answer.trim()])
      .filter(([, answer]) => answer.length > 0);
    if (cleaned.length === 0) return;

    const record = {
      id,
      text,
      level: typeof level === 'number' ? level : null,
      answers: cleaned,
      updatedAt: Date.now(),
    };
    state.prompts.set(id, record);
    await idbPut('prompts', record);
    await idbPut('pending', {
      key: `${id}:${cleaned.length}:${record.updatedAt}`,
      payload: { id, text, level: record.level, answers: cleaned },
    });
    await refreshPendingCount();
  }

  async function uploadChunk(chunk) {
    await api('/index', {
      method: 'POST',
      body: {
        clientId: clientId(),
        source: 'userscript',
        prompts: chunk.map((row) => row.payload),
      },
    });
    for (const row of chunk) await idbDelete('pending', row.key);
    return chunk.length;
  }

  async function flushUploads() {
    const rows = await idbAll('pending');
    if (rows.length === 0) return { uploaded: 0, skipped: 0 };
    let uploaded = 0;
    let skipped = 0;
    // Batch 40 prompts (~2.4k answers) per request.
    for (let offset = 0; offset < rows.length; offset += 40) {
      const chunk = rows.slice(offset, offset + 40);
      try {
        uploaded += await uploadChunk(chunk);
      } catch (error) {
        warn('upload failed, keeping queue', error);
        // A rejected payload (HTTP 400) would wedge the whole queue forever, so
        // retry its prompts one by one and drop only the ones the API refuses.
        if (!/API 400/.test(String(error.message))) {
          setStatus(`Upload failed — ${error.message}`);
          break;
        }
        for (const row of chunk) {
          try {
            uploaded += await uploadChunk([row]);
          } catch (rowError) {
            warn('dropping prompt the API rejected', row.payload && row.payload.id, rowError);
            await idbDelete('pending', row.key);
            skipped += 1;
          }
        }
      }
    }
    await refreshPendingCount();
    if (skipped > 0) setStatus(`Uploaded ${uploaded} prompts · skipped ${skipped} the API rejected`);
    else if (uploaded > 0) setStatus(`Uploaded ${uploaded} prompts to the local API`);
    return { uploaded, skipped };
  }

  async function handleGameResponse(url, init, response) {
    let data;
    try {
      data = await response.json();
    } catch {
      return;
    }

    let pathname = '';
    try {
      pathname = new URL(url, location.href).pathname;
    } catch {
      return;
    }

    if (/\/api\/krillion\/duel\/?$/.test(pathname)) {
      captureDuelState(data);
      return;
    }

    if (/\/api\/krillion\/deal\/?$/.test(new URL(url, location.href).pathname)) {
      if (!Array.isArray(data.prompts)) return;
      state.deal = { prompts: data.prompts, tickets: data.tickets || {} };
      for (const prompt of data.prompts) {
        const existing = state.prompts.get(prompt.id);
        if (!existing) {
          const record = { id: prompt.id, text: prompt.text, level: prompt.level ?? null, answers: [], updatedAt: Date.now() };
          state.prompts.set(prompt.id, record);
          await idbPut('prompts', record);
        }
      }
      renderHelper();
      return;
    }

    if (/\/api\/krillion\/rooms\/lineup\/?$/.test(new URL(url, location.href).pathname)) {
      // Multiplayer rooms never request a solo deal or an answer bank: they poll
      // the lineup endpoint, which returns the prompts played so far. Record them
      // so the detected prompt is never empty in a room.
      if (!Array.isArray(data.prompts)) return;
      const lineup = data.prompts
        .map((entry) => (entry && entry.question ? entry.question : entry))
        .filter((prompt) => prompt && prompt.id && typeof prompt.text === 'string');
      for (const prompt of lineup) {
        const existing = state.prompts.get(prompt.id);
        if (!existing) {
          const record = {
            id: prompt.id,
            text: prompt.text,
            level: typeof prompt.level === 'number' ? prompt.level : null,
            answers: [],
            updatedAt: Date.now(),
          };
          state.prompts.set(prompt.id, record);
          await idbPut('prompts', record);
        }
      }
      // The lineup ends with the prompt the room is playing or preloading next.
      const latest = lineup[lineup.length - 1];
      if (latest) {
        state.currentPromptId = latest.id;
        state.currentPromptAt = Date.now();
      }
      renderHelper();
      return;
    }

    if (/\/api\/krillion\/answers\/?$/.test(new URL(url, location.href).pathname)) {
      const promptId = new URL(url, location.href).searchParams.get('prompt');
      if (!promptId || !Array.isArray(data.answers)) return;
      state.currentPromptId = promptId;
      state.currentPromptAt = Date.now();
      const prompt =
        state.prompts.get(promptId) ||
        (state.deal && state.deal.prompts.find((entry) => entry.id === promptId)) ||
        null;
      if (!prompt) return;
      await storeBank(prompt, data.answers);
      renderHelper();
      return;
    }

    if (/\/api\/krillion\/answer\/?$/.test(new URL(url, location.href).pathname) && init && init.body) {
      let sent = null;
      try {
        sent = JSON.parse(init.body);
      } catch {
        return;
      }
      if (!sent || !sent.promptId || !sent.answer) return;
      const accepted = data && data.accepted === true;
      await api('/feedback', {
        method: 'POST',
        body: {
          promptId: sent.promptId,
          answer: typeof data?.answer === 'string' ? data.answer : sent.answer,
          outcome: accepted ? 'accepted' : 'rejected',
          points: typeof data?.points === 'number' ? data.points : undefined,
          eventId: `tm-${sent.promptId}-${Date.now()}`,
        },
      }).catch(() => undefined);
    }
  }

  function hookFetch() {
    const view = typeof unsafeWindow !== 'undefined' ? unsafeWindow : window;
    const original = view.fetch;
    if (!original || original.__krillionHooked) return;
    view.fetch = function patchedFetch(input, init) {
      const promise = original.apply(this, arguments);
      try {
        const url = typeof input === 'string' ? input : input && input.url;
        if (url && (url.includes('/api/krillion/') || url.includes('/rest/v1/rpc/krillion_duel'))) {
          promise
            .then((response) => {
              if (response.ok) {
                return handleGameResponse(url, init, response.clone()).catch((error) =>
                  warn('response capture failed', error),
                );
              }
              return undefined;
            })
            .catch(() => undefined);
        }
      } catch (error) {
        warn('fetch hook failed', error);
      }
      return promise;
    };
    view.fetch.__krillionHooked = true;
    log('fetch hook installed');
  }

  // ---------------------------------------------------------------------------
  // Online divers and the 1 vs 1 rating range filter
  // ---------------------------------------------------------------------------
  // The pre-start screen renders .kd-versus with one .kd-fighter per side, so
  // both names and both Elo values are on screen before the first prompt. The
  // filter only ever acts there, by pressing the game's own "Leave before it
  // starts" button: the game documents that as leaving with no rating change.
  // Nothing is forged - it is the same click a player makes.
  const DUEL_VERSUS = '.kd-versus';
  const DUEL_HUNT = '.kd-hunt';
  const DUEL_FOE = '.kd-fighter[data-side="foe"]';
  const DUEL_YOU = '.kd-fighter[data-side="you"]';
  const DUEL_LEAVE = '.kd-versus-leave';
  // The 1 vs 1 lobby renders its queue button as .kd-play inside .kd-play-group.
  // Clicking it is the same "Find a match" a player presses; nothing is forged.
  const DUEL_LOBBY = '.kd-lobby';
  const DUEL_PLAY = '.kd-play-group .kd-play';
  const REQUEUE_DELAY_MS = 5_000;
  const REQUEUE_GIVE_UP_MS = 60_000;
  const SIGHTING_FLUSH_MS = 15_000;
  const ONLINE_TAB_LIMIT = 25;

  function readRating(node) {
    if (!node) return null;
    const value = Number(String(node.textContent || '').replace(/[^0-9]/g, ''));
    return Number.isFinite(value) && value > 0 ? value : null;
  }

  function sightingKey(sighting) {
    const name = normalize(sighting.name);
    if (!name) return null;
    if (state.selfName && name === normalize(state.selfName)) return null;
    return [
      sighting.source,
      sighting.id || name,
      sighting.matchId || '',
      Math.floor((sighting.at || Date.now()) / 60_000),
    ].join('|');
  }

  function recordSighting(sighting) {
    if (!sighting || !sighting.name) return;
    const key = sightingKey(sighting);
    if (!key || state.sightings.has(key)) return;
    state.sightings.set(key, {
      id: sighting.id || undefined,
      name: String(sighting.name).slice(0, 40),
      rating: Number.isFinite(sighting.rating) ? Math.round(sighting.rating) : undefined,
      look: sighting.look || undefined,
      source: sighting.source,
      roomId: sighting.roomId || undefined,
      matchId: sighting.matchId || undefined,
      at: sighting.at || Date.now(),
    });
    if (state.sightings.size >= 20) flushSightings().catch(() => undefined);
  }

  async function flushSightings(force = false) {
    if (state.sightings.size === 0 && !state.inQueue) return;
    if (!force && Date.now() - state.lastSightingFlushAt < 4000) return;
    const batch = [...state.sightings.entries()].slice(0, 100);
    const body = {
      clientId: clientId(),
      selfName: state.selfName || undefined,
      sightings: batch.map(([, value]) => value),
    };
    // A heartbeat, not a headcount: the game's "N divers searching" counter is
    // server-side and climbs without bound, so the API counts the clients it
    // can actually see sitting in the queue instead.
    if (state.inQueue) body.queue = { at: Date.now() };
    state.lastSightingFlushAt = Date.now();
    try {
      const payload = await api('/players/observe', { method: 'POST', body });
      if (payload && Number.isFinite(payload.queueClients)) {
        state.queueClients = payload.queueClients;
        updateDuelStatus();
      }
      for (const [key] of batch) state.sightings.delete(key);
    } catch (error) {
      warn('sighting upload failed', error);
    }
  }

  function captureDuelState(data) {
    if (!data || data.ok !== true) return;
    const me = data.me === 'b' ? 'b' : 'a';
    const mine = data[me];
    const foe = data[me === 'a' ? 'b' : 'a'];
    if (mine && mine.name) state.selfName = mine.name;
    for (const player of [mine, foe]) {
      if (!player || !player.name) continue;
      recordSighting({
        id: player.id,
        name: player.name,
        rating: player.rating,
        look: player.look,
        source: 'duel',
        matchId: data.id,
        at: Date.now(),
      });
    }
  }

  function readDuelDom() {
    const versus = document.querySelector(DUEL_VERSUS);
    if (versus) {
      const foeName = (versus.querySelector(`${DUEL_FOE} .kd-fighter-name`)?.textContent || '')
        .replace(/\s*\(you\)\s*$/i, '')
        .trim();
      const youName = (versus.querySelector(`${DUEL_YOU} .kd-fighter-name`)?.textContent || '')
        .replace(/\s*\(you\)\s*$/i, '')
        .trim();
      const foeRating = readRating(versus.querySelector(`${DUEL_FOE} .kd-fighter-rating`));
      const myRating = readRating(versus.querySelector(`${DUEL_YOU} .kd-fighter-rating`));
      if (youName) state.selfName = youName;
      return {
        phase: 'versus',
        foe: { name: foeName || 'opponent', rating: foeRating },
        myRating,
        leave: versus.querySelector(DUEL_LEAVE),
        key: `${foeName}|${foeRating}`,
      };
    }
    if (document.querySelector(DUEL_HUNT)) return { phase: 'queue', key: 'queue' };
    return { phase: 'none', key: '' };
  }

  function rangeDecision(myRating, foeRating) {
    const below = Math.max(0, Number(settings.rangeBelow) || 0);
    const above = Math.max(0, Number(settings.rangeAbove) || 0);
    const low = myRating - below;
    const high = myRating + above;
    return { low, high, ok: foeRating >= low && foeRating <= high };
  }

  function updateDuelStatus() {
    if (!els.duelStatus) return;
    const dom = state.duelDom;
    const lines = [];
    if (dom?.phase === 'versus') {
      lines.push(`Opponent: ${dom.foe.name}${dom.foe.rating ? ` (${dom.foe.rating} Elo)` : ''}`);
      if (dom.myRating) lines.push(`you ${dom.myRating}`);
    } else if (dom?.phase === 'queue') {
      lines.push(
        state.queueClients ? `Searching · ${state.queueClients} queueing (helper)` : 'Searching for an opponent',
      );
    } else if (state.requeueAt) {
      lines.push(`Requeueing in ${Math.max(1, Math.ceil((state.requeueAt - Date.now()) / 1000))}s`);
    } else {
      lines.push('Not in 1 vs 1 right now');
    }
    if (state.rangeDecision) lines.push(state.rangeDecision.text);
    els.duelStatus.textContent = lines.join(' · ');
    if (els.duelRangePreview) {
      const mine = dom?.phase === 'versus' ? dom.myRating : state.lastMyRating;
      const below = Math.max(0, Number(settings.rangeBelow) || 0);
      const above = Math.max(0, Number(settings.rangeAbove) || 0);
      els.duelRangePreview.textContent = mine
        ? `Accept ${mine - below} - ${mine + above} Elo`
        : `Accept ${below} below to ${above} above your rating`;
    }
  }

  function checkDuelScreen() {
    const dom = readDuelDom();
    state.duelDom = dom;
    if (dom.phase === 'versus' && dom.myRating) state.lastMyRating = dom.myRating;

    if (dom.phase === 'versus' && dom.foe.name && dom.foe.name !== 'opponent') {
      recordSighting({
        name: dom.foe.name,
        rating: dom.foe.rating || undefined,
        source: 'duel-screen',
        at: Date.now(),
      });
    }

    // A heartbeat while the queue screen is up; the API counts the clients it
    // saw in the last minute instead of trusting the game's climbing counter.
    state.inQueue = dom.phase === 'queue';
    if (!state.inQueue) state.queueClients = null;
    tickRequeue();

    if (dom.phase !== 'versus') {
      state.rangeCancelledKey = null;
      if (dom.phase === 'none') state.rangeDecision = null;
      updateDuelStatus();
      return;
    }

    if (!settings.rangeFilter || !dom.foe.rating || !dom.myRating) {
      state.rangeDecision = null;
      updateDuelStatus();
      return;
    }

    const decision = rangeDecision(dom.myRating, dom.foe.rating);
    if (decision.ok) {
      state.rangeDecision = { text: `In range (${decision.low}-${decision.high})` };
      state.rangeCancelledKey = null;
      updateDuelStatus();
      return;
    }

    state.rangeDecision = {
      text: `Skipped ${dom.foe.name} ${dom.foe.rating}: outside ${decision.low}-${decision.high}`,
    };
    if (state.rangeCancelledKey === dom.key) {
      updateDuelStatus();
      return;
    }
    if (!dom.leave) {
      warn('leave button not found on the versus screen');
      updateDuelStatus();
      return;
    }
    state.rangeCancelledKey = dom.key;
    log(`range filter: leaving ${dom.foe.name} (${dom.foe.rating}) outside ${decision.low}-${decision.high}`);
    dom.leave.click();
    // The game does not put you back in the queue after "Leave before it
    // starts", so ask it again once the five seconds are up.
    state.requeueAt = Date.now() + REQUEUE_DELAY_MS;
    setStatus(`Left ${dom.foe.name}; requeueing in ${Math.round(REQUEUE_DELAY_MS / 1000)}s`);
    updateDuelStatus();
  }

  function clearRequeue() {
    state.requeueAt = 0;
  }

  /** Presses the game's own "Find a match" once the five-second wait is over. */
  function tickRequeue() {
    if (!state.requeueAt) return;
    if (!settings.rangeFilter) {
      clearRequeue();
      return;
    }
    const now = Date.now();
    if (now < state.requeueAt) return;
    if (state.duelDom?.phase === 'queue') {
      // The game already put us back in the queue (an opponent dodged us).
      clearRequeue();
      return;
    }
    if (state.duelDom?.phase === 'versus') return;
    if (now - state.requeueAt > REQUEUE_GIVE_UP_MS) {
      clearRequeue();
      warn('range filter: could not requeue automatically');
      setStatus('Could not requeue automatically — press “Find a match”');
      updateDuelStatus();
      return;
    }
    const lobby = document.querySelector(DUEL_LOBBY);
    const button = document.querySelector(DUEL_PLAY);
    if (!lobby || !button || button.disabled || button.getAttribute('aria-busy') === 'true') return;
    clearRequeue();
    button.click();
    log('range filter: requeued after skipping a match');
    setStatus('Requeued for 1 vs 1');
    updateDuelStatus();
  }

  function watchDuelScreen() {
    setInterval(() => {
      try {
        checkDuelScreen();
      } catch (error) {
        warn('duel watcher failed', error);
      }
    }, 400);
    setInterval(() => {
      flushSightings().catch(() => undefined);
    }, SIGHTING_FLUSH_MS);
  }

  // ---------------------------------------------------------------------------
  // Prompt detection and auto-mode
  // ---------------------------------------------------------------------------
  // Only elements the game renders the active prompt into. `.kr-prompt` is the
  // prompt card every mode (solo, rooms, 1 vs 1) renders the live prompt into.
  // Page headings (h1/h2) are deliberately absent: they hold the site chrome
  // ("Krillion, But Endless - Krillion Unlimited"), which is not a prompt and
  // matches nothing in the index.
  const PROMPT_SELECTORS = ['.kr-prompt', '[data-prompt-text]', '.prompt-text', '#prompt-text', '[data-testid="prompt"]'];
  // How long a prompt the game last asked its answer bank for still counts as current.
  const NETWORK_PROMPT_MAX_AGE_MS = 5 * 60 * 1000;

  function visibleText(node) {
    if (!node) return '';
    const rect = node.getBoundingClientRect();
    if (rect.width < 8 || rect.height < 8) return '';
    return (node.innerText || node.textContent || '').trim();
  }

  function isChromeText(text) {
    const norm = normalize(text);
    if (!norm) return true;
    const title = normalize(document.title);
    return Boolean(title) && (norm === title || norm.includes(title) || title.includes(norm));
  }

  function detectPromptText() {
    if (settings.promptSelector) {
      const node = document.querySelector(settings.promptSelector);
      const text = visibleText(node);
      if (text && !isChromeText(text)) return text;
    }
    for (const selector of PROMPT_SELECTORS) {
      for (const node of document.querySelectorAll(selector)) {
        if (node.closest('#krh-panel')) continue;
        // A card that is animating out still holds its prompt for a moment.
        if (node.closest('[data-leaving]')) continue;
        const text = visibleText(node);
        if (text && text.length > 6 && text.length < 200 && !isChromeText(text)) return text;
      }
    }
    // Next: the longest indexed prompt whose text is on the page.
    const bodyText = document.body ? document.body.innerText.toLowerCase() : '';
    if (bodyText) {
      let best = '';
      for (const prompt of state.prompts.values()) {
        if (prompt.text.length <= best.length || prompt.text.length < 10) continue;
        if (bodyText.includes(prompt.text.toLowerCase())) best = prompt.text;
      }
      if (best) return best;
    }
    // Last: the prompt the game most recently requested an answer bank for.
    const current = state.currentPromptId ? state.prompts.get(state.currentPromptId) : null;
    if (current && Date.now() - state.currentPromptAt < NETWORK_PROMPT_MAX_AGE_MS) return current.text;
    return '';
  }

  // The game can swap the prompt without the fetch hook seeing a new request (a
  // cached answer bank, a replaced fetch, or an in-page render), which left the
  // Helper tab showing the previous prompt until the next deal landed. Follow the
  // page instead: re-detect when the DOM changes so the detected prompt is live.
  function schedulePromptCheck() {
    if (state.tab !== 'helper' || state.promptCheckTimer) return;
    state.promptCheckTimer = setTimeout(() => {
      state.promptCheckTimer = null;
      if (state.tab !== 'helper') return;
      const text = detectPromptText();
      if (!text || text === (state.currentPrompt || '')) return;
      renderHelper();
    }, 300);
  }

  function watchPromptChanges() {
    try {
      const observer = new MutationObserver((records) => {
        for (const record of records) {
          const target = record.target;
          const node = target && target.nodeType === 1 ? target : target && target.parentElement;
          if (node && node.closest && node.closest('#krh-panel')) continue;
          schedulePromptCheck();
          return;
        }
      });
      observer.observe(document.body, { childList: true, characterData: true, subtree: true });
    } catch (error) {
      warn('prompt watcher failed', error);
    }
    // Background tabs throttle mutation delivery, so check again on return.
    document.addEventListener('visibilitychange', () => {
      if (document.visibilityState === 'visible') schedulePromptCheck();
    });
    window.addEventListener('focus', schedulePromptCheck);
  }

  async function answersFor(text) {
    const norm = normalize(text);
    if (!norm) return null;
    const local = [...state.prompts.values()].find((prompt) => normalize(prompt.text) === norm);
    if (local && local.answers.length > 0) {
      const answers = local.answers
        .map(([tier, answer]) => ({ text: answer, value: pointForTier(tier), band: 'medium', score: 0.6 }))
        .sort((a, b) => b.value - a.value);
      return { promptId: local.id, prompt: local.text, answers, source: 'local' };
    }
    try {
      const result = await api(`/prompt-lookup?q=${encodeURIComponent(text)}&limit=3`);
      const match = result.matches && result.matches[0];
      if (!match) return null;
      return {
        promptId: match.promptId,
        prompt: match.prompt,
        answers: match.answers,
        similarity: match.similarity,
        method: match.method,
        source: 'server',
      };
    } catch (error) {
      warn('lookup failed', error);
      return null;
    }
  }

  // Text fields that are never the answer box: chat, room/name entry, search, etc.
  const NON_ANSWER_HINTS = /chat|message|say\b|name|nick|username|player|room|join|code|search|password|email|login|sign ?in|invite|lobby|comment|filter|link|token/i;
  const CHAT_CONTAINER = '[class*="chat"], [id*="chat"], [data-chat], [class*="lobby"], [class*="room"], [class*="name"], [class*="nick"]';
  const ANSWER_HINTS = /answer|guess|response/i;

  function describeNode(node) {
    return [
      node.placeholder,
      node.getAttribute('aria-label'),
      node.name,
      node.id,
      typeof node.className === 'string' ? node.className : '',
    ]
      .join(' ')
      .toLowerCase();
  }

  function looksLikeAnswerBox(node) {
    if (NON_ANSWER_HINTS.test(describeNode(node))) return false;
    if (node.closest(CHAT_CONTAINER)) return false;
    return true;
  }

  function findAnswerInput() {
    if (settings.answerInputSelector) {
      const node = document.querySelector(settings.answerInputSelector);
      if (node && looksLikeAnswerBox(node)) return node;
    }
    const inputs = [...document.querySelectorAll('input[type="text"], input:not([type]), textarea')];
    const usable = inputs.filter((node) => {
      if (node.closest('#krh-panel')) return false;
      if (node.disabled || node.readOnly) return false;
      const rect = node.getBoundingClientRect();
      if (rect.width <= 40 || rect.height <= 10 || getComputedStyle(node).visibility === 'hidden') return false;
      return looksLikeAnswerBox(node);
    });
    // Prefer a field the game labels as the answer box; fall back to the first
    // usable one so games without a placeholder still work.
    return usable.find((node) => ANSWER_HINTS.test(describeNode(node))) || usable[0] || null;
  }

  function setNativeValue(input, value) {
    const proto = input instanceof HTMLTextAreaElement ? HTMLTextAreaElement.prototype : HTMLInputElement.prototype;
    const setter = Object.getOwnPropertyDescriptor(proto, 'value')?.set;
    if (setter) setter.call(input, value);
    else input.value = value;
    input.dispatchEvent(new Event('input', { bubbles: true }));
    input.dispatchEvent(new Event('change', { bubbles: true }));
  }

  function submitAnswer(input) {
    if (settings.submitSelector) {
      const button = document.querySelector(settings.submitSelector);
      if (button) {
        button.click();
        return true;
      }
    }
    const form = input.form;
    if (form) {
      const button = form.querySelector('button[type="submit"], input[type="submit"]');
      if (button) {
        button.click();
        return true;
      }
      form.requestSubmit();
      return true;
    }
    // Enter sends a chat message too, so only press it on a real answer box.
    if (!ANSWER_HINTS.test(describeNode(input))) return false;
    input.dispatchEvent(new KeyboardEvent('keydown', { key: 'Enter', code: 'Enter', bubbles: true }));
    input.dispatchEvent(new KeyboardEvent('keyup', { key: 'Enter', code: 'Enter', bubbles: true }));
    return true;
  }

  async function tryAutoAnswer() {
    if (!settings.autoMode || state.harvesting) return;
    const text = detectPromptText();
    if (!text) {
      setStatus('AUTO: waiting for a prompt');
      return;
    }
    const result = await answersFor(text);
    if (!result || !result.answers || result.answers.length === 0) {
      setStatus('AUTO: no indexed answer yet');
      return;
    }
    const best = result.answers.find((answer) => bandAtLeast(answer.band, settings.minBand)) || null;
    if (!best) {
      setStatus(`AUTO: nothing at ${settings.minBand} confidence`);
      return;
    }
    const now = Date.now();
    if (state.lastAutoPromptId === result.promptId && now - state.lastAutoAt < 8000) return;
    const input = findAnswerInput();
    if (!input) {
      setStatus('AUTO: answer box not found');
      return;
    }
    state.lastAutoPromptId = result.promptId;
    state.lastAutoAt = now;
    setNativeValue(input, best.text);
    setStatus(`AUTO: “${best.text}” (${best.band})`);
    await sleep(Math.min(settings.autoDelayMs, 2000));
    if (!submitAnswer(input)) setStatus('AUTO: answer filled — click submit; set a submit selector in Settings');
    api('/feedback', {
      method: 'POST',
      body: {
        promptId: result.promptId,
        answer: best.text,
        outcome: 'offered',
        points: best.value,
        eventId: `tm-offer-${result.promptId}-${now}`,
      },
    }).catch(() => undefined);
  }

  // ---------------------------------------------------------------------------
  // Harvesting: deal + bank requests at a polite pace
  // ---------------------------------------------------------------------------
  async function harvest(runs) {
    if (state.harvesting) return;
    state.harvesting = true;
    renderStatus();
    let indexed = 0;
    try {
      for (let i = 0; i < runs && state.harvesting; i += 1) {
        setStatus(`Harvesting deal ${i + 1}/${runs}…`);
        const deal = await gameFetch('/api/krillion/deal', { method: 'POST', body: { mode: 'classic' } });
        if (!Array.isArray(deal.prompts)) break;
        state.deal = { prompts: deal.prompts, tickets: deal.tickets || {} };
        for (const prompt of deal.prompts) {
          if (!state.harvesting) break;
          const ticket = deal.tickets && deal.tickets[prompt.id];
          if (!ticket) continue;
          try {
            const bank = await gameFetch(
              `/api/krillion/answers?prompt=${encodeURIComponent(prompt.id)}&ticket=${encodeURIComponent(ticket)}`,
            );
            await storeBank(prompt, bank.answers);
            indexed += 1;
            setStatus(`Harvesting: ${indexed} prompts indexed, ${state.pendingCount} queued`);
          } catch (error) {
            warn('bank fetch failed', prompt.id, error);
          }
          await sleep(settings.harvestDelayMs + Math.random() * 400);
        }
      }
    } finally {
      state.harvesting = false;
      await flushUploads();
      setStatus(`Harvest done: ${indexed} prompts this run`);
      renderStatus();
    }
  }

  async function indexCurrentRound() {
    if (!state.deal || !Array.isArray(state.deal.prompts)) {
      setStatus('Play or deal a round first — no tickets captured yet');
      return;
    }
    let indexed = 0;
    for (const prompt of state.deal.prompts) {
      const ticket = state.deal.tickets && state.deal.tickets[prompt.id];
      if (!ticket) continue;
      try {
        const bank = await gameFetch(
          `/api/krillion/answers?prompt=${encodeURIComponent(prompt.id)}&ticket=${encodeURIComponent(ticket)}`,
        );
        await storeBank(prompt, bank.answers);
        indexed += 1;
      } catch (error) {
        warn('round bank failed', prompt.id, error);
      }
      await sleep(settings.harvestDelayMs);
    }
    await flushUploads();
    setStatus(`Round indexed: ${indexed} prompts`);
    renderStatus();
  }

  // ---------------------------------------------------------------------------
  // Chat bot
  // ---------------------------------------------------------------------------
  // The bot watches the room's real chat log and answers in the room's own chat
  // bar exactly like a player would: every line it says is typed into the game
  // chat, and it never fakes a system reply.
  const BOT_PREFIX = 'portik';
  // Short prefixes that work the same way, e.g. "/p ans".
  const BOT_PREFIX_ALIASES = ['p'];
  const GITHUB_LINK = 'github.com/yazanb850';

  const TIER_NAMES = [
    'Plankton',
    'Too Clever',
    'Schooler',
    'Rare',
    'Deep Cut',
    'One in a Krillion',
  ];
  const TIER_POINTS = [0, 1, 2, 3, 4, 5].map(pointForTier);

  const CHAT_MAX_LENGTH = 200; // Krillion's CHAT_MAX_LENGTH
  // Krillion requires at least 2200ms between messages. Keeping this short
  // means a question asked in chat is answered while it is still live.
  const CHAT_GAP = 2500;
  const CHAT_REFUSED_TEXT =
    "That message wasn't sent. Keep the chat friendly.";
  // Krillion shows its refusal notice at most once per 4000ms.
  const CHAT_REFUSED_NOTICE_GAP = 4000;
  // Pause before sending anything after a refused message.
  const CHAT_REFUSED_PAUSE = 5000;
  // A mute only blocks the "ans" command.
  const CHAT_MUTE_MS = 3 * 60 * 1000;
  // Nobody can mute again until answers were back this long.
  const CHAT_MUTE_COOLDOWN = 5 * 60 * 1000;
  const CHAT_UNMUTE_COOLDOWN = 10 * 60 * 1000;
  // The player whose mute took effect gets the worst answers until
  // this long after the mute ends (expired or unmuted).
  const CHAT_MUTE_PENALTY_MS = 5 * 60 * 1000;
  const CHAT_MUTE_TAUNT_DELAY = 5000;
  const CHAT_USER_COOLDOWN = 10000;
  const CHAT_QUEUE_LIMIT = 5;
  // More new lines than this in one scan means a history load or re-render.
  const CHAT_BULK_LIMIT = 5;
  const WELCOME_DELAY = 5000;
  const WELCOME_REPEAT = 15 * 60 * 1000;

  const CHAT_HELP =
    `cmds for /${BOT_PREFIX}` +
    (BOT_PREFIX_ALIASES.length ? ` (or /${BOT_PREFIX_ALIASES[0]}):` : ':') +
    ' ans - the answer' +
    ' | say <text> - I repeat it' +
    ` | mute - no answers ${formatWait(CHAT_MUTE_MS)}` +
    ` | unmute - answers back (every ${formatWait(CHAT_UNMUTE_COOLDOWN)})` +
    ' | stats - bot stats' +
    ' | about - who I am' +
    ' | lang <language> - change language';
  // No punctuation right after commands: players copy "help!" literally.
  const WELCOME_MESSAGE =
    "Hi, I'm an answer bot - I can tell you an answer for the current " +
    `question. Type /${BOT_PREFIX} help to see what I can do`;
  const CHAT_ABOUT =
    `I'm an answer bot made by ${GITHUB_LINK} - I give a top answer ` +
    'for the current question. ' +
    `Ask with /${BOT_PREFIX} ans, all commands: /${BOT_PREFIX} help`;

  const ESCAPED_PREFIX = [BOT_PREFIX, ...BOT_PREFIX_ALIASES]
    .map((prefix) => prefix.replace(/[.*+?^${}()|[\]\\]/g, '\\$&'))
    .join('|');
  const CHAT_PREFIX = new RegExp(
    `^\\/(?:${ESCAPED_PREFIX})(?:\\s+(\\S+))?(?:\\s|$)`,
    'i',
  );
  const CHAT_SAY = new RegExp(
    `^\\/(?:${ESCAPED_PREFIX})\\s+say\\s+(.+)$`,
    'i',
  );
  const CHAT_COMMANDS = [
    'ans',
    'say',
    'lang',
    'mute',
    'unmute',
    'stats',
    'about',
    'help',
  ];
  // Alternative command words, e.g. "/p answer" works like "/p ans".
  const CHAT_COMMAND_ALIASES = { answer: 'ans' };
  const CHAT_LANGUAGES = [
    'english',
    'klingon',
    'mandarin',
    'indian',
    'ido',
    'krillish',
  ];
  const KRILLISH_WORDS = [
    'abulele',
    'assfish',
    "kirk's dik dik",
    'big yahu',
    'john morgan',
    '/p say',
    'dead body',
    'joe mama',
  ];
  const CHAT_TRANSLATIONS = {
    klingon: [
      ['I am not sure...', "jIyajbe'..."],
      ['I know! its', "vISov! 'oH"],
      [' thats for muting me :(', " jIghImmo' 'oH :("],
      ['answers are already muted', "jangmey tlhaplu'taH"],
      [' left).', " mevta'.)"],
      ['I was muted recently, ', "ghorgh jIghImpu'... "],
      ['mute is available again in ', "ghImqa'laHmeH poH: "],
      ['OK, no answers for ', "lu', jangbe' "],
      ['Other commands still work.', "latlh ra' QaptaH."],
      ['answers are not muted.', "jangmey tlhapbe'lu'."],
      ['unmute was used recently, ', "ghoghHa'pu'... "],
      ['try again in ', "qa'laH: "],
      ['OK, answers are back! Try ', "lu', jangmey chegh! "],
      ['cmds for ', "ra'mey: "],
      [' ans - the answer', ' ans - jang'],
      [' | say <text> - I repeat it', " | say <text> - vIjatlhqa'"],
      [' | mute - no answers ', " | mute - jangbe' "],
      [
        ' | unmute - answers back (every ',
        ' | unmute - jangmey chegh (motlh ',
      ],
      [' | stats - bot stats', " | stats - bot mI'"],
      [' | about - who I am', " | about - jIH 'Iv"],
      [
        ' | lang <language> - change language',
        ' | lang <language> - choH Hol',
      ],
      ['Language changed to ', 'choH Hol: '],
      ['Available languages: ', 'Holmey: '],
      ['Unknown language. Choose: ', "Hol Sovbe'lu'. yIwIv: "],
      ['uptime ', 'poH '],
      [' | answers given ', " | jangmey nobta' "],
      [' | unique users ', " | lo'wI' motlh "],
      [' | interactions ', ' | jatlhmey '],
      ["I'm an answer bot made by ", "jIjangbogh bot jIH, chenmoHta' "],
      [
        ' - I give a top answer for the current question. Ask with ',
        ' - DaHjaj QIn jang vInob. jangmeH ',
      ],
      [
        "Hi, I'm an answer bot - I can tell you an answer for the current question. Type ",
        'nuqneH, jIjangbogh bot jIH. DaHjaj QIn janglaH. yIghItlh ',
      ],
      [' to see what I can do', " nuq vIlaH 'e' leghmeH"],
    ],
    mandarin: [
      ['I am not sure...', '我不确定……'],
      ['I know! its', '我知道！答案是'],
      [' thats for muting me :(', ' 这是你禁言我的惩罚 :('],
      ['answers are already muted', '答案已经被禁用'],
      [' left).', ' 后解除）。'],
      ['I was muted recently, ', '我刚才被禁言过，'],
      ['mute is available again in ', '还需等待才能再次禁言：'],
      ['OK, no answers for ', '好的，暂停回答'],
      ['Other commands still work.', '其他命令仍可使用。'],
      ['answers are not muted.', '答案没有被禁用。'],
      ['unmute was used recently, ', '刚才已经解除过禁言，'],
      ['try again in ', '请稍后再试：'],
      ['OK, answers are back! Try ', '好的，答案恢复了！试试'],
      ['cmds for ', '命令：'],
      [' ans - the answer', ' ans - 获取答案'],
      [' | say <text> - I repeat it', ' | say <text> - 重复内容'],
      [' | mute - no answers ', ' | mute - 暂停回答 '],
      [' | unmute - answers back (every ', ' | unmute - 恢复回答（每隔'],
      [' | stats - bot stats', ' | stats - 机器人统计'],
      [' | about - who I am', ' | about - 关于机器人'],
      [
        ' | lang <language> - change language',
        ' | lang <language> - 更改语言',
      ],
      ['Language changed to ', '语言已更改为'],
      ['Available languages: ', '可用语言：'],
      ['Unknown language. Choose: ', '未知语言。请选择：'],
      ['uptime ', '运行时间 '],
      [' | answers given ', ' | 已回答 '],
      [' | unique users ', ' | 独立用户 '],
      [' | interactions ', ' | 互动 '],
      ["I'm an answer bot made by ", '我是答题机器人，作者 '],
      [
        ' - I give a top answer for the current question. Ask with ',
        ' ——为当前问题提供热门答案。使用',
      ],
      [
        "Hi, I'm an answer bot - I can tell you an answer for the current question. Type ",
        '你好，我是答题机器人，可以回答当前问题。输入',
      ],
      [' to see what I can do', ' 查看可用命令'],
    ],
    indian: [
      ['I am not sure...', 'मुझे यक़ीन नहीं है...'],
      ['I know! its', 'मुझे पता है! जवाब है'],
      [' thats for muting me :(', ' मुझे म्यूट करने की सज़ा :('],
      ['answers are already muted', 'जवाब पहले से म्यूट हैं'],
      [' left).', ' बाकी)।'],
      ['I was muted recently, ', 'मुझे हाल ही में म्यूट किया गया था, '],
      [
        'mute is available again in ',
        'फिर से म्यूट करने के लिए प्रतीक्षा करें: ',
      ],
      ['OK, no answers for ', 'ठीक है, जवाब बंद '],
      ['Other commands still work.', 'बाकी कमांड काम करेंगे।'],
      ['answers are not muted.', 'जवाब म्यूट नहीं हैं।'],
      ['unmute was used recently, ', 'हाल ही में अनम्यूट किया गया था, '],
      ['try again in ', 'फिर कोशिश करें: '],
      ['OK, answers are back! Try ', 'ठीक है, जवाब फिर शुरू! आज़माएँ '],
      ['cmds for ', 'कमांड: '],
      [' ans - the answer', ' ans - जवाब'],
      [' | say <text> - I repeat it', ' | say <text> - मैं इसे दोहराऊँगा'],
      [' | mute - no answers ', ' | mute - जवाब बंद '],
      [' | unmute - answers back (every ', ' | unmute - जवाब चालू (हर '],
      [' | stats - bot stats', ' | stats - बॉट आँकड़े'],
      [' | about - who I am', ' | about - मेरे बारे में'],
      [
        ' | lang <language> - change language',
        ' | lang <language> - भाषा बदलें',
      ],
      ['Language changed to ', 'भाषा बदलकर '],
      ['Available languages: ', 'उपलब्ध भाषाएँ: '],
      ['Unknown language. Choose: ', 'अज्ञात भाषा। चुनें: '],
      ['uptime ', 'चलने का समय '],
      [' | answers given ', ' | दिए गए जवाब '],
      [' | unique users ', ' | अलग-अलग उपयोगकर्ता '],
      [' | interactions ', ' | बातचीत '],
      ["I'm an answer bot made by ", 'मैं जवाब देने वाला बॉट हूँ, निर्माता '],
      [
        ' - I give a top answer for the current question. Ask with ',
        ' - मौजूदा सवाल का लोकप्रिय जवाब देता हूँ। पूछें ',
      ],
      [
        "Hi, I'm an answer bot - I can tell you an answer for the current question. Type ",
        'नमस्ते, मैं जवाब देने वाला बॉट हूँ। मौजूदा सवाल का जवाब देने के लिए लिखें ',
      ],
      [' to see what I can do', ' और कमांड देखें'],
    ],
    ido: [
      ['I am not sure...', 'Me ne esas certa...'],
      ['I know! its', 'Me savas! Lua'],
      [' thats for muting me :(', ' to esas pro ke tu mutigis me :('],
      ['answers are already muted', 'respondi esas ja mutigita'],
      [' left).', ' ankore).'],
      ['I was muted recently, ', 'On mutigis me recente, '],
      ['mute is available again in ', 'mute itere posiblos pos '],
      ['OK, no answers for ', 'Bone, nula respondo dum '],
      ['Other commands still work.', 'Altra komandi funcionas ankore.'],
      ['answers are not muted.', 'respondi ne esas mutigita.'],
      ['unmute was used recently, ', 'On demutigis recente, '],
      ['try again in ', 'probisez itere pos '],
      ['OK, answers are back! Try ', 'Bone, respondi retrovenas! Probez '],
      ['cmds for ', 'komandi por '],
      [' ans - the answer', ' ans - la respondo'],
      [' | say <text> - I repeat it', ' | say <text> - me ripetos ol'],
      [' | mute - no answers ', ' | mute - nula respondi dum '],
      [
        ' | unmute - answers back (every ',
        ' | unmute - respondi retrovenas (singla ',
      ],
      [' | stats - bot stats', ' | stats - statistiki'],
      [' | about - who I am', ' | about - pri me'],
      [
        ' | lang <language> - change language',
        ' | lang <language> - chanjar la linguo',
      ],
      ['Language changed to ', 'La linguo chanjesis a '],
      ['Available languages: ', 'Disponebla linguo: '],
      ['Unknown language. Choose: ', 'Nekonocata linguo. Elekt ez: '],
      ['uptime ', 'dur-tempo '],
      [' | answers given ', ' | donita respondi '],
      [' | unique users ', ' | diversa uzanti '],
      [' | interactions ', ' | interagadi '],
      ["I'm an answer bot made by ", 'Me esas respondanta roboto da '],
      [
        ' - I give a top answer for the current question. Ask with ',
        ' - me donas populara respondo a la nuna questiono. Demandez per ',
      ],
      [
        "Hi, I'm an answer bot - I can tell you an answer for the current question. Type ",
        'Saluto! Me esas respondanta roboto e povas respondar la nuna questiono. Skribez ',
      ],
      [' to see what I can do', ' por vidar mea komandi'],
    ],
  };
  const KRILLISH_PROTECTED_COMMANDS = new Set([
    'ans',
    'say',
    'lang',
    'mute',
    'unmute',
    'stats',
    'about',
    'help',
    'english',
    'klingon',
    'mandarin',
    'indian',
    'ido',
    'krillish',
    // Keep the GitHub link readable in Krillish.
    ...GITHUB_LINK.split(/[^\p{L}\p{N}]+/u),
  ]);

  let chatLanguage = 'english';

  const chat = {
    queue: [],
    sending: false,
    mutedUntil: -Infinity,
    lastUnmuteAt: -Infinity,
    lastSentAt: 0,
    pausedUntil: 0,
    lastRefusalAt: -Infinity,
    lastMuter: null,
    enabledAt: null,
    answersGiven: 0,
    interactions: 0,
    users: new Set(),
    seenLines: new WeakSet(),
    knownLogs: new WeakSet(),
    userLastCommand: new Map(),
    scanTimer: null,
    welcomeTimer: null,
    welcomedRoom: null,
  };

  function chatRoomKey() {
    return `${location.pathname}${location.search}`.slice(0, 80);
  }

  function formatChatText(text, translate = true) {
    if (chatLanguage === 'krillish') {
      return text.replace(
        /\/(?:portik|p)\b|[\p{L}\p{N}]+(?:['’][\p{L}\p{N}]+)*/giu,
        (word) =>
          word.startsWith('/') ||
          KRILLISH_PROTECTED_COMMANDS.has(word.toLowerCase())
            ? word
            : KRILLISH_WORDS[Math.floor(Math.random() * KRILLISH_WORDS.length)],
      );
    }

    const translations = translate && CHAT_TRANSLATIONS[chatLanguage];

    if (!translations) {
      return text;
    }

    return translations.reduce(
      (result, [english, translated]) =>
        result.split(english).join(translated),
      text,
    );
  }

  function formatUptime(ms) {
    const total = Math.floor(ms / 1000);
    const days = Math.floor(total / 86400);
    const hours = Math.floor((total % 86400) / 3600);
    const minutes = Math.floor((total % 3600) / 60);
    const seconds = total % 60;

    if (days) return `${days}d ${hours}h ${minutes}m`;
    if (hours) return `${hours}h ${minutes}m`;
    if (minutes) return `${minutes}m ${seconds}s`;
    return `${seconds}s`;
  }

  function describeStats() {
    const uptime = chat.enabledAt
      ? formatUptime(Date.now() - chat.enabledAt)
      : '0s';

    return (
      `uptime ${uptime}` +
      ` | answers given ${chat.answersGiven}` +
      ` | unique users ${chat.users.size}` +
      ` | interactions ${chat.interactions}`
    );
  }

  function isAnswersMuted() {
    return Date.now() < chat.mutedUntil;
  }

  function formatWait(ms) {
    const seconds = Math.max(1, Math.ceil(ms / 1000));

    return seconds < 60 ? `${seconds}s` : `${Math.ceil(seconds / 60)} min`;
  }

  function tierForPoints(points) {
    let best = 0;

    for (let index = 1; index < TIER_POINTS.length; index += 1) {
      if (
        Math.abs(TIER_POINTS[index] - points) <
        Math.abs(TIER_POINTS[best] - points)
      ) {
        best = index;
      }
    }

    return best;
  }

  function setChatInputValue(input, value) {
    const setter = Object.getOwnPropertyDescriptor(
      HTMLInputElement.prototype,
      'value',
    )?.set;

    if (setter) {
      setter.call(input, value);
    } else {
      input.value = value;
    }

    input.dispatchEvent(new Event('input', { bubbles: true }));
  }

  function getChatControls() {
    if (settings.chatInputSelector) {
      const override = document.querySelector(settings.chatInputSelector);

      const form = override && override.closest('form');

      if (form && !override.disabled && !override.readOnly) {
        return {
          form,
          field: override,
          button: form?.querySelector('.kr-chat-send') ?? null,
        };
      }
    }

    for (const form of document.querySelectorAll('form.kr-chat-bar')) {
      const field = form.querySelector('input.kr-chat-field');

      if (field && !field.disabled && !field.readOnly) {
        return {
          form,
          field,
          button: form.querySelector('.kr-chat-send'),
        };
      }
    }

    return null;
  }

  function getRefusalNotices() {
    return [...document.querySelectorAll('.kr-chat-sys')].filter(
      (line) => line.textContent.trim() === CHAT_REFUSED_TEXT,
    );
  }

  // Resolves to "sent", "refused" (blocked by Krillion's chat filter)
  // or "failed" (chat unavailable).
  async function sendChatMessage(text) {
    for (let attempt = 0; attempt < 3; attempt++) {
      const wait =
        Math.max(chat.lastSentAt + CHAT_GAP, chat.pausedUntil) - Date.now();

      if (wait > 0) {
        await sleep(wait);
      }

      if (!settings.chatBot) {
        return 'failed';
      }

      const controls = getChatControls();

      if (!controls || controls.button?.hasAttribute('data-cooling')) {
        await sleep(1000);
        continue;
      }

      const { form, field } = controls;

      if (!form) {
        await sleep(1000);
        continue;
      }

      // Preserve anything the user is typing in chat.
      const draft = field.value === text ? '' : field.value;
      const noticesBefore = new Set(getRefusalNotices());

      setChatInputValue(field, text);

      // Allow React to apply the new draft.
      await sleep(50);

      form.requestSubmit();

      await sleep(150);

      // Krillion clears the field only when the send is accepted.
      const sent = field.value !== text;

      if (field.isConnected && (draft || !sent)) {
        setChatInputValue(field, draft);
      }

      if (sent) {
        chat.lastSentAt = Date.now();
        return 'sent';
      }

      // The notice is skipped when the last refusal was under 4s ago.
      const now = Date.now();
      const refused =
        getRefusalNotices().some((line) => !noticesBefore.has(line)) ||
        now - chat.lastRefusalAt < CHAT_REFUSED_NOTICE_GAP;

      if (refused) {
        chat.lastRefusalAt = now;
        return 'refused';
      }

      // Rejected silently: we sent too soon, so wait and try again.
      chat.lastSentAt = now;
    }

    return 'failed';
  }

  async function pumpChatQueue() {
    if (chat.sending) {
      return;
    }

    chat.sending = true;

    try {
      while (chat.queue.length && settings.chatBot) {
        const item = chat.queue.shift();

        // Answers queued before a mute are dropped.
        if (item.kind === 'ans' && isAnswersMuted()) {
          continue;
        }

        let { text, fallback, knownAnswer, onSent } = item;

        // An answer is looked up only now, so it answers the question that is
        // on screen when the reply is actually sent.
        if (item.prepare) {
          try {
            const prepared = await item.prepare();

            if (!prepared) {
              continue;
            }

            ({ text, fallback = null, knownAnswer = false, onSent = null } =
              prepared);
          } catch (error) {
            warn('chat reply could not be prepared', error);
            continue;
          }
        }

        let result = await sendChatMessage(text);
        let finalText = text;

        // The player's name may be what tripped the filter.
        if (result === 'refused' && fallback) {
          log('chat refused, retrying without name');
          finalText = fallback;
          result = await sendChatMessage(fallback);
        }

        if (result === 'refused') {
          chat.pausedUntil = Date.now() + CHAT_REFUSED_PAUSE;
        }

        if (result === 'sent' && knownAnswer) {
          chat.answersGiven++;
        }

        if (result === 'sent') {
          onSent?.();
        }

        renderChatStatus();
        log(`chat ${result}: ${finalText}`);
      }
    } finally {
      chat.sending = false;
    }
  }

  function enqueueChat(
    text,
    kind = 'info',
    {
      fallback = null,
      knownAnswer = false,
      onSent = null,
      translate = true,
      prepare = null,
      priority = kind === 'ans',
    } = {},
  ) {
    if (!settings.chatBot || (kind === 'ans' && isAnswersMuted())) {
      return;
    }

    if (chat.queue.length >= CHAT_QUEUE_LIMIT) {
      // A player's answer request is never dropped: make room by dropping an
      // older greeting or info line instead.
      if (!priority) {
        return;
      }

      const infoAt = chat.queue.findIndex((queued) => !queued.priority);

      if (infoAt === -1) {
        return;
      }

      chat.queue.splice(infoAt, 1);
    }

    const item = {
      text: prepare
        ? text
        : formatChatText(text, translate).slice(0, CHAT_MAX_LENGTH),
      kind,
      fallback:
        !prepare &&
        fallback &&
        formatChatText(fallback, translate).slice(0, CHAT_MAX_LENGTH),
      knownAnswer,
      onSent,
      priority: Boolean(priority),
      prepare,
    };

    // Answers jump ahead of greetings and other info lines.
    if (priority) {
      const infoAt = chat.queue.findIndex((queued) => !queued.priority);
      chat.queue.splice(infoAt === -1 ? chat.queue.length : infoAt, 0, item);
    } else {
      chat.queue.push(item);
    }

    pumpChatQueue().catch(warn);
  }

  // The chat line for an answer, exactly like a player types it:
  // "<name> I know! its <answer> (<rarity>)". The nameless fallback is what
  // Krillion's chat filter usually trips on.
  function answerLine(name, body) {
    if (chatLanguage === 'krillish') {
      return {
        text: formatChatText(`${name} ${body}`),
        fallback: formatChatText(body),
      };
    }

    const answerPrefix = 'I know! its ';
    const localizedBody = body.startsWith(answerPrefix)
      ? `${formatChatText(answerPrefix)}${body.slice(answerPrefix.length)}`
      : body === 'I am not sure...'
        ? formatChatText(body)
        : body;

    return { text: `${name} ${localizedBody}`, fallback: localizedBody };
  }

  // The live question on screen. The project's detection already falls back to
  // the prompt the game most recently asked its answer bank for.
  async function resolvePrompt() {
    const text = detectPromptText();

    if (!text) {
      return null;
    }

    try {
      const result = await api(
        `/prompt-lookup?q=${encodeURIComponent(text)}&limit=1`,
      );
      const match = result.matches && result.matches[0];

      return match ? { id: match.promptId, text: match.prompt } : null;
    } catch (error) {
      warn('chat prompt lookup failed', error);
      return null;
    }
  }

  // The answer for the live question, or "I am not sure..." when the question
  // or its answer bank is unknown.
  async function answerForCurrentPrompt(worst) {
    const notSure = 'I am not sure...';
    const prompt = await resolvePrompt();

    if (!prompt) {
      return { body: notSure, known: false };
    }

    try {
      const data = await api(`/helper/${encodeURIComponent(prompt.id)}`);

      const answers = (data.answers || []).filter(
        (item) =>
          typeof item.text === 'string' &&
          item.text.trim() &&
          Number.isFinite(item.value),
      );

      if (!answers.length) {
        warn(`no known answers for "${prompt.text}"`);
        return { body: notSure, known: false };
      }

      const target = (worst ? Math.min : Math.max)(
        ...answers.map((item) => item.value),
      );
      const tied = answers.filter((item) => item.value === target);
      const pick = tied[Math.floor(Math.random() * tied.length)];
      const rarity =
        TIER_NAMES[tierForPoints(pick.value)] || `${pick.value} pts`;

      return { body: `I know! its ${pick.text.trim()} (${rarity})`, known: true };
    } catch (error) {
      warn('chat answer lookup failed', error);
      return { body: notSure, known: false };
    }
  }

  // Answers are looked up when the reply is about to be sent, so a reply that
  // waited in the queue still answers the question on screen.
  async function replyWithAnswer(name) {
    // Players who recently used mute get the lowest-scoring answer.
    // chat.mutedUntil is when the last mute ended (or will end).
    const worst =
      name === chat.lastMuter &&
      Date.now() < chat.mutedUntil + CHAT_MUTE_PENALTY_MS;

    enqueueChat(`${name} I am not sure...`, 'ans', {
      translate: false,
      prepare: async () => {
        const answer = await answerForCurrentPrompt(worst);
        const line = answerLine(name, answer.body);

        return {
          ...line,
          knownAnswer: answer.known,
          // Tell the muter why their answer was bad.
          onSent: worst
            ? () =>
                setTimeout(
                  () => enqueueChat(`${name} thats for muting me :(`),
                  CHAT_MUTE_TAUNT_DELAY,
                )
            : null,
        };
      },
    });
  }

  function readChatLine(line) {
    const nameElement = line.querySelector(':scope > b');

    if (!nameElement) {
      return null;
    }

    let body = '';
    let afterName = false;

    for (const node of line.childNodes) {
      if (node === nameElement) {
        afterName = true;
      } else if (afterName) {
        body += node.textContent;
      }
    }

    return {
      name: nameElement.textContent.trim() || 'friend',
      body: body.trim(),
    };
  }

  function handleChatLine(line) {
    // Never react to our own messages.
    if (line.closest('[data-mine]')) {
      return;
    }

    const message = readChatLine(line);
    const command = message && CHAT_PREFIX.exec(message.body);

    if (!command) {
      return;
    }

    const word = (command[1] || 'help').toLowerCase();
    const action = CHAT_COMMAND_ALIASES[word] || word;

    if (!CHAT_COMMANDS.includes(action)) {
      return;
    }

    const sayText =
      action === 'say' ? CHAT_SAY.exec(message.body)?.[1].trim() : null;
    const requestedLanguage =
      action === 'lang'
        ? message.body.slice(command[0].length).trim().toLowerCase()
        : '';

    if (action === 'say' && !sayText) {
      return;
    }

    const now = Date.now();

    // The cooldown is per player: another player asking the same question is
    // a new request, not a duplicate one.
    if (
      now - (chat.userLastCommand.get(message.name) || 0) < CHAT_USER_COOLDOWN
    ) {
      return;
    }

    chat.userLastCommand.set(message.name, now);
    chat.interactions++;
    chat.users.add(message.name);

    log(`${message.name}: ${BOT_PREFIX} ${action}`);

    // A mute only silences answers; other commands keep working. The player
    // asked directly, so say why nothing is coming instead of going quiet.
    if (action === 'ans' && isAnswersMuted()) {
      enqueueChat(
        `${message.name} answers are muted ` +
          `(${formatWait(chat.mutedUntil - now)} left).`,
      );
      return;
    }

    if (action === 'ans') {
      replyWithAnswer(message.name).catch(console.error);
    } else if (action === 'say') {
      enqueueChat(sayText, 'info', { translate: false });
    } else if (action === 'lang') {
      if (!requestedLanguage) {
        enqueueChat(
          `${message.name} Available languages: ${CHAT_LANGUAGES.join(', ')}.`,
        );
      } else if (CHAT_LANGUAGES.includes(requestedLanguage)) {
        chatLanguage = requestedLanguage;
        enqueueChat(`${message.name} Language changed to ${requestedLanguage}.`);
      } else {
        enqueueChat(
          `${message.name} Unknown language. Choose: ${CHAT_LANGUAGES.join(', ')}.`,
        );
      }
    } else if (action === 'stats') {
      enqueueChat(`${message.name} ${describeStats()}`);
    } else if (action === 'about') {
      enqueueChat(`${message.name} ${CHAT_ABOUT}`);
    } else if (action === 'help') {
      enqueueChat(`${message.name} ${CHAT_HELP}`);
    } else if (action === 'mute') {
      handleMute(message.name, now);
    } else {
      handleUnmute(message.name, now);
    }
  }

  function handleMute(name, now) {
    if (now < chat.mutedUntil) {
      enqueueChat(
        `${name} answers are already muted ` +
          `(${formatWait(chat.mutedUntil - now)} left).`,
      );
      return;
    }

    // chat.mutedUntil is also when answers came back after an unmute.
    const remuteAt = chat.mutedUntil + CHAT_MUTE_COOLDOWN;

    if (now < remuteAt) {
      enqueueChat(
        `${name} I was muted recently, ` +
          `mute is available again in ${formatWait(remuteAt - now)}.`,
      );
      return;
    }

    chat.mutedUntil = now + CHAT_MUTE_MS;
    chat.lastMuter = name;

    enqueueChat(
      `${name} OK, no answers for ${formatWait(CHAT_MUTE_MS)}. ` +
        `Other commands still work.`,
    );
  }

  function handleUnmute(name, now) {
    if (now >= chat.mutedUntil) {
      enqueueChat(`${name} answers are not muted.`);
      return;
    }

    const unmuteAt = chat.lastUnmuteAt + CHAT_UNMUTE_COOLDOWN;

    if (now < unmuteAt) {
      enqueueChat(
        `${name} unmute was used recently, ` +
          `try again in ${formatWait(unmuteAt - now)}.`,
      );
      return;
    }

    chat.mutedUntil = now;
    chat.lastUnmuteAt = now;

    enqueueChat(`${name} OK, answers are back! Try /${BOT_PREFIX} ans.`);
  }

  function scanChat(handle = settings.chatBot) {
    const logEntries = [];

    for (const log of document.querySelectorAll('.kr-chat-log')) {
      const fresh = [...log.querySelectorAll('p.kr-chat-said')].filter(
        (line) => !chat.seenLines.has(line),
      );

      for (const line of fresh) {
        chat.seenLines.add(line);
      }

      // A newly mounted log only contains history.
      if (!chat.knownLogs.has(log)) {
        chat.knownLogs.add(log);
        continue;
      }

      if (fresh.length > CHAT_BULK_LIMIT) {
        continue;
      }

      const at = new Date().toISOString();

      for (const line of fresh) {
        const message = readChatLine(line);

        if (message?.body) {
          logEntries.push({ at, name: message.name, message: message.body });
          recordSighting({ name: message.name, source: 'room-chat', roomId: chatRoomKey() });
        }

        if (handle) {
          handleChatLine(line);
        }
      }
    }

    if (logEntries.length) {
      saveChatLog(logEntries);
    }

    if (settings.chatBot && getChatControls()) {
      scheduleWelcome(chatRoomKey());
    }
  }

  // Only player messages (p.kr-chat-said) are logged, never system lines.
  function saveChatLog(lines) {
    for (const line of lines) {
      api('/chat-log', {
        method: 'POST',
        body: { author: line.name, text: line.message, roomId: chatRoomKey() },
      }).catch((error) => warn('chat log save failed', error.message));
    }
  }

  // Greet 5 seconds after joining a room, then every 15 minutes
  // while we stay in that room with the CHAT-BOT on.
  function scheduleWelcome(room) {
    if (!settings.chatBot || !room || chat.welcomedRoom === room) {
      return;
    }

    clearTimeout(chat.welcomeTimer);
    chat.welcomedRoom = room;

    const sendWelcome = () => {
      if (
        !settings.chatBot ||
        chatRoomKey() !== room ||
        chat.welcomedRoom !== room
      ) {
        chat.welcomedRoom = null;
        return;
      }

      if (getChatControls()) {
        enqueueChat(WELCOME_MESSAGE);
      }

      chat.welcomeTimer = setTimeout(sendWelcome, WELCOME_REPEAT);
    };

    chat.welcomeTimer = setTimeout(sendWelcome, WELCOME_DELAY);
  }

  function isChatMutation(mutation) {
    return (
      mutation.type === 'childList' &&
      [...mutation.addedNodes].some(
        (node) =>
          node.nodeType === Node.ELEMENT_NODE &&
          (node.matches?.('.kr-chat-log, .kr-said, .kr-chat-said') ||
            node.querySelector?.('.kr-chat-log, .kr-chat-said')),
      )
    );
  }

  function watchChat() {
    const observer = new MutationObserver((mutations) => {
      if (!mutations.some(isChatMutation)) {
        return;
      }

      clearTimeout(chat.scanTimer);
      chat.scanTimer = setTimeout(scanChat, 50);
    });

    observer.observe(document.body, {
      childList: true,
      subtree: true,
    });

    // Treat everything already in chat as history.
    scanChat(false);
  }

  function setChatBot(enabled) {
    settings.chatBot = Boolean(enabled);
    saveSettings();
    chat.queue.length = 0;
    chat.enabledAt = settings.chatBot ? Date.now() : null;

    // Ignore commands sent while the bot was off.
    scanChat(false);

    if (settings.chatBot) {
      scheduleWelcome(chatRoomKey());
    }

    if (els.chatTabToggle) els.chatTabToggle.checked = settings.chatBot;
    renderChatStatus();
    setStatus(settings.chatBot ? 'CHAT-BOT on' : 'CHAT-BOT off');
    log(`chat bot ${settings.chatBot ? 'enabled' : 'disabled'}`);
  }

  function renderChatStatus() {
    if (!els.chatStatus) {
      return;
    }

    const muted = Math.max(0, chat.mutedUntil - Date.now());

    els.chatStatus.textContent = settings.chatBot
      ? `Enabled · ${chatLanguage} · ${describeStats()}` +
        (muted ? ` · answers muted (${formatWait(muted)} left)` : '')
      : 'Disabled';
  }

  // ---------------------------------------------------------------------------
  // UI
  // ---------------------------------------------------------------------------
  const STYLE = `
    :host { all: initial; }
    .panel {
      position: fixed; top: 16px; right: 16px; width: 360px; max-height: 78vh;
      display: flex; flex-direction: column; z-index: 2147483000;
      font: 13px/1.45 "Segoe UI", system-ui, sans-serif;
      color: #e6edf3; background: #0d1117; border: 1px solid #30363d;
      border-radius: 10px; box-shadow: 0 12px 40px rgba(0,0,0,.55); overflow: hidden;
    }
    .bar { display: flex; align-items: center; gap: 8px; padding: 9px 12px; background: #161b22; cursor: move; }
    .bar strong { font-size: 13px; letter-spacing: .2px; }
    .dot { width: 8px; height: 8px; border-radius: 50%; background: #f85149; }
    .dot.on { background: #3fb950; }
    .spacer { flex: 1; }
    button { font: inherit; color: #e6edf3; background: #21262d; border: 1px solid #30363d;
      border-radius: 6px; padding: 4px 9px; cursor: pointer; }
    button:hover { background: #30363d; }
    button.primary { background: #1f6feb; border-color: #1f6feb; }
    button.danger { background: #7d2020; border-color: #a03030; }
    button:disabled { opacity: .5; cursor: default; }
    .tabs { display: flex; flex-wrap: wrap; gap: 2px; padding: 6px 8px; background: #0d1117; border-bottom: 1px solid #21262d; }
    .tabs button { border: none; background: transparent; padding: 4px 8px; border-radius: 5px; }
    .tabs button.active { background: #21262d; }
    .body { padding: 10px 12px; overflow: auto; flex: 1; }
    .muted { color: #8b949e; }
    .row { display: flex; gap: 6px; align-items: center; }
    .row.wrap { flex-wrap: wrap; }
    .prompt { background: #161b22; border: 1px solid #21262d; border-radius: 6px; padding: 7px 8px; margin-bottom: 8px; }
    .answer { display: flex; align-items: center; gap: 8px; padding: 5px 6px; border-radius: 5px; }
    .answer:hover { background: #161b22; }
    .answer .text { flex: 1; }
    .badge { font-size: 10px; text-transform: uppercase; letter-spacing: .4px; padding: 1px 5px; border-radius: 4px; }
    .badge.high { background: #1a7f37; }
    .badge.medium { background: #9e6a03; }
    .badge.low { background: #3d444d; }
    .badge.none { background: #30363d; color: #8b949e; }
    .pts { font-size: 11px; color: #8b949e; min-width: 30px; text-align: right; }
    input[type=text], input[type=number], input[type=password], select, textarea {
      font: inherit; color: #e6edf3; background: #0d1117; border: 1px solid #30363d;
      border-radius: 6px; padding: 5px 7px; width: 100%; box-sizing: border-box;
    }
    input[type=range] { width: 100%; accent-color: #1f6feb; margin: 2px 0 0; }
    label.field { display: block; margin-bottom: 8px; }
    label.field span { display: block; color: #8b949e; font-size: 11px; margin-bottom: 3px; }
    .chat { display: flex; flex-direction: column; gap: 5px; max-height: 240px; overflow: auto; margin-bottom: 8px; }
    .line { padding: 4px 6px; border-radius: 5px; background: #161b22; }
    .line.bot { background: #12261a; }
    .line.system { background: #2d1b1b; }
    .line .who { font-size: 10px; color: #8b949e; text-transform: uppercase; }
    .status { padding: 6px 12px; border-top: 1px solid #21262d; color: #8b949e; font-size: 11px; }
    .close { padding: 0 6px; }
  `;

  function h(tag, attrs = {}, children = []) {
    const node = document.createElement(tag);
    for (const [key, value] of Object.entries(attrs)) {
      if (key === 'class') node.className = value;
      else if (key === 'text') node.textContent = value;
      else if (key.startsWith('on') && typeof value === 'function') node.addEventListener(key.slice(2), value);
      else if (value === false || value === undefined || value === null) continue;
      else if (value === true) node.setAttribute(key, '');
      else node.setAttribute(key, String(value));
    }
    for (const child of [].concat(children)) {
      if (child === null || child === undefined) continue;
      node.append(child instanceof Node ? child : document.createTextNode(String(child)));
    }
    return node;
  }

  function buildPanel() {
    const host = document.createElement('div');
    host.id = 'krh-panel';
    host.style.all = 'initial';
    const shadow = host.attachShadow({ mode: 'open' });
    const style = document.createElement('style');
    style.textContent = STYLE;

    const dot = h('span', { class: 'dot' });
    const title = h('strong', { text: 'Krillion Answer Helper' });
    const autoLabel = h('span', { class: 'muted', text: 'AUTO' });
    els.autoToggle = h('input', { type: 'checkbox' });
    els.autoToggle.checked = settings.autoMode;
    els.autoToggle.addEventListener('change', () => {
      settings.autoMode = els.autoToggle.checked;
      saveSettings();
      setStatus(settings.autoMode ? 'AUTO-MODE on' : 'AUTO-MODE off');
      renderStatus();
    });
    els.dot = dot;

    const tabs = h('div', { class: 'tabs' });
    const tabsByName = { helper: 'Helper', divers: 'Divers', duel: '1v1', index: 'Index', answers: 'Answers', chat: 'Chat', settings: 'Settings' };
    els.tabButtons = {};
    for (const [key, label] of Object.entries(tabsByName)) {
      const button = h('button', { text: label, onclick: () => switchTab(key) });
      els.tabButtons[key] = button;
      tabs.append(button);
    }

    els.body = h('div', { class: 'body' });
    els.status = h('div', { class: 'status', text: 'Starting…' });

    const panel = h('div', { class: 'panel' }, [
      h('div', { class: 'bar' }, [
        dot,
        title,
        h('span', { class: 'spacer' }),
        autoLabel,
        els.autoToggle,
        h('button', { class: 'close', text: '×', title: 'Hide panel', onclick: () => host.remove() }),
      ]),
      tabs,
      els.body,
      els.status,
    ]);

    shadow.append(style, panel);
    document.documentElement.append(host);
    state.panel = host;

    makeDraggable(panel, panel.querySelector('.bar'));
    switchTab(state.tab);
    return host;
  }

  function makeDraggable(panel, handle) {
    let dragging = false;
    let offsetX = 0;
    let offsetY = 0;
    handle.addEventListener('pointerdown', (event) => {
      if (event.target.closest('input, button')) return;
      dragging = true;
      const rect = panel.getBoundingClientRect();
      offsetX = event.clientX - rect.left;
      offsetY = event.clientY - rect.top;
      handle.setPointerCapture(event.pointerId);
    });
    handle.addEventListener('pointermove', (event) => {
      if (!dragging) return;
      panel.style.left = `${Math.max(0, event.clientX - offsetX)}px`;
      panel.style.top = `${Math.max(0, event.clientY - offsetY)}px`;
      panel.style.right = 'auto';
    });
    handle.addEventListener('pointerup', () => {
      dragging = false;
    });
  }

  function switchTab(tab) {
    state.tab = tab;
    for (const [key, button] of Object.entries(els.tabButtons)) {
      button.classList.toggle('active', key === tab);
    }
    els.body.replaceChildren();
    if (tab === 'helper') renderHelper();
    else if (tab === 'divers') renderDivers();
    else if (tab === 'duel') renderDuel();
    else if (tab === 'index') renderIndex();
    else if (tab === 'answers') renderAnswers();
    else if (tab === 'chat') renderChat();
    else renderSettings();
  }

  function setStatus(text) {
    if (els.status) els.status.textContent = text;
  }

  function renderStatus() {
    if (els.dot) els.dot.classList.toggle('on', Boolean(settings.autoMode));
    if (els.autoToggle) els.autoToggle.checked = Boolean(settings.autoMode);
  }

  function renderHelper() {
    if (state.tab !== 'helper' || !els.body) return;
    els.body.replaceChildren();

    const detected = detectPromptText();
    state.currentPrompt = detected || null;
    els.body.append(
      h('div', { class: 'prompt' }, [
        h('div', { class: 'muted', text: 'Detected prompt' }),
        h('div', { text: detected || 'Nothing detected yet — play a round.' }),
      ]),
      h('div', { class: 'row', style: 'margin-bottom:8px' }, [
        h('button', {
          class: 'primary',
          text: 'Find answers',
          onclick: async () => {
            const text = detectPromptText();
            if (!text) {
              setStatus('No prompt text found');
              return;
            }
            const result = await answersFor(text);
            if (result) showAnswers(result);
            else setStatus('No match for that prompt yet');
          },
        }),
        h('button', {
          text: 'Crawl this round',
          onclick: async () => {
            await indexCurrentRound();
            renderHelper();
          },
        }),
      ]),
    );
    els.answersBox = h('div');
    els.body.append(els.answersBox);
    els.helperCount = h('div', {
      class: 'muted',
      style: 'margin-top:8px',
      text: `${state.prompts.size} prompts in the local index · ${state.pendingCount} waiting to upload`,
    });
    els.body.append(els.helperCount);
  }

  function showAnswers(result) {
    if (!els.answersBox) return;
    els.answersBox.replaceChildren();
    const header = h('div', { class: 'muted', style: 'margin-bottom:4px' }, [
      `${result.prompt}${result.method ? ` · ${result.method}` : ''}${result.similarity ? ` · ${result.similarity}` : ''}`,
    ]);
    els.answersBox.append(header);
    const answers = (result.answers || []).slice(0, 12);
    if (answers.length === 0) {
      els.answersBox.append(h('div', { class: 'muted', text: 'No answers indexed for this prompt.' }));
      return;
    }
    for (const answer of answers) {
      els.answersBox.append(
        h('div', { class: 'answer' }, [
          h('span', { class: `badge ${answer.band || 'none'}`, text: answer.band || 'none' }),
          h('span', { class: 'text', text: answer.text }),
          h('span', { class: 'pts', text: `${answer.value ?? ''}` }),
          h('button', {
            text: 'Use',
            title: 'Fill the answer box',
            onclick: () => {
              const input = findAnswerInput();
              if (!input) {
                setStatus('Answer box not found — set a selector in Settings');
                return;
              }
              setNativeValue(input, answer.text);
              setStatus(`Filled “${answer.text}”`);
            },
          }),
        ]),
      );
    }
  }

  function renderIndex() {
    els.body.replaceChildren();
    const count = h('input', { type: 'number', min: '1', max: '60', value: '5' });
    els.indexCount = h('div', { class: 'muted', text: `${state.pendingCount} waiting to upload` });
    els.body.append(
      h('div', { class: 'prompt' }, [
        h('div', { class: 'muted', text: 'Local index' }),
        h('div', { text: `${state.prompts.size} prompts stored locally` }),
        els.indexCount,
      ]),
      h('div', { class: 'row wrap', style: 'margin-bottom:8px' }, [
        h('button', { class: 'primary', text: 'Index current round', onclick: () => indexCurrentRound().then(renderIndex) }),
        h('button', { text: 'Upload now', onclick: () => flushUploads().then(renderIndex) }),
        h('button', {
          text: 'Refresh stats',
          onclick: async () => {
            try {
              const stats = await api('/stats');
              setStatus(`Server: ${stats.prompts} prompts, ${stats.answers} answers, ${stats.prompts_with_spread} spreads`);
            } catch (error) {
              setStatus(`Server unreachable: ${error.message}`);
            }
          },
        }),
      ]),
      h('div', { class: 'row', style: 'margin-bottom:6px' }, [
        h('span', { class: 'muted', text: 'Deals to harvest' }),
        count,
      ]),
      h('div', { class: 'row wrap' }, [
        h('button', {
          class: 'primary',
          text: 'Harvest',
          onclick: async () => {
            const runs = Math.min(Math.max(Number(count.value) || 1, 1), 60);
            await harvest(runs);
            renderIndex();
          },
        }),
        h('button', {
          class: 'danger',
          text: 'Stop',
          onclick: () => {
            state.harvesting = false;
            setStatus('Stopping after the current request…');
          },
        }),
      ]),
      h('div', { class: 'muted', style: 'margin-top:8px' }, [
        'Harvesting asks the game for new deals and banks at a slow, polite pace and obeys its wait hints.',
      ]),
    );
  }

  function renderAnswers() {
    els.body.replaceChildren();
    const input = h('input', { type: 'text', placeholder: 'Search prompts or answers…' });
    const results = h('div');
    const search = async () => {
      results.replaceChildren();
      const query = normalize(input.value);
      if (!query) return;
      const local = [...state.prompts.values()]
        .filter((prompt) => normalize(prompt.text).includes(query) || prompt.answers.some(([, text]) => normalize(text).includes(query)))
        .slice(0, 10);
      for (const prompt of local) {
        results.append(
          h('div', { class: 'prompt' }, [
            h('div', { text: prompt.text }),
            h('div', { class: 'muted', text: prompt.answers.map(([, text]) => text).slice(0, 6).join(' · ') }),
          ]),
        );
      }
      try {
        const remote = await api(`/answers/search?q=${encodeURIComponent(input.value)}&limit=15`);
        for (const answer of remote.answers || []) {
          results.append(
            h('div', { class: 'answer' }, [
              h('span', { class: `badge ${answer.verified ? 'high' : 'low'}`, text: answer.verified ? 'verified' : 'unverified' }),
              h('span', { class: 'text', text: `${answer.text} — ${answer.prompt}` }),
              h('span', { class: 'pts', text: `${answer.value}` }),
            ]),
          );
        }
      } catch (error) {
        results.append(h('div', { class: 'muted', text: `Local API unreachable: ${error.message}` }));
      }
      if (results.childElementCount === 0) results.append(h('div', { class: 'muted', text: 'No matches.' }));
    };
    input.addEventListener('keydown', (event) => {
      if (event.key === 'Enter') search();
    });
    els.body.append(h('div', { class: 'row', style: 'margin-bottom:8px' }, [input, h('button', { text: 'Search', onclick: search })]), results);
  }


  function renderChat() {
    els.body.replaceChildren();
    els.chatStatus = h('div', { class: 'muted' });
    els.chatTabToggle = h('input', { type: 'checkbox' });
    els.chatTabToggle.checked = Boolean(settings.chatBot);
    els.chatTabToggle.addEventListener('change', () =>
      setChatBot(els.chatTabToggle.checked),
    );

    els.body.append(
      h('label', { class: 'row', style: 'margin-bottom:8px' }, [
        h('span', { class: 'muted', text: 'CHAT-BOT' }),
        els.chatTabToggle,
      ]),
      els.chatStatus,
      h('div', { class: 'muted', style: 'margin-top:8px' }, [
        'The bot reads the room chat log and answers in the room chat bar, exactly like a player. It only speaks where the game has a chat bar.',
      ]),
      h('div', { class: 'muted', style: 'margin-top:8px' }, [
        `Commands: /${BOT_PREFIX} ans, say <text>, lang <language>, mute, unmute, stats, about, help.`,
      ]),
    );
    renderChatStatus();
  }

  function fmtAge(seconds) {
    if (seconds === null || seconds === undefined) return 'never';
    if (seconds < 60) return `${seconds}s ago`;
    if (seconds < 3600) return `${Math.round(seconds / 60)}m ago`;
    if (seconds < 86400) return `${Math.round(seconds / 3600)}h ago`;
    return `${Math.round(seconds / 86400)}d ago`;
  }

  function renderDivers() {
    els.body.replaceChildren();
    const input = h('input', { type: 'text', placeholder: 'Search a diver by name…' });
    const onlineOnly = h('input', { type: 'checkbox' });
    onlineOnly.checked = true;
    const results = h('div');
    const summary = h('div', { class: 'muted', style: 'margin-bottom:8px' });

    const search = async () => {
      results.replaceChildren();
      summary.textContent = 'Searching…';
      try {
        const query = input.value.trim();
        const payload = await api(
          `/players?q=${encodeURIComponent(query)}&online=${onlineOnly.checked ? '1' : '0'}&limit=${ONLINE_TAB_LIMIT}`,
        );
        const queued = payload.queue?.clients;
        summary.textContent = `${payload.online} online · ${payload.total} known${queued ? ` · ${queued} queueing (helper)` : ''}`;
        const players = payload.players || [];
        if (players.length === 0) {
          results.append(
            h('div', {
              class: 'muted',
              text: query
                ? 'No diver matches that name.'
                : 'Nobody recorded yet. Play a 1 vs 1 or sync the leaderboard.',
            }),
          );
          return;
        }
        for (const player of players) {
          results.append(
            h('div', { class: 'answer' }, [
              h('span', { class: `badge ${player.online ? 'high' : 'none'}`, text: player.online ? 'online' : 'offline' }),
              h('span', { class: 'text' }, [
                h('div', { text: player.name }),
                h('div', {
                  class: 'muted',
                  text: `${player.rating ?? '—'} Elo · ${player.wins}W/${player.losses}L/${player.draws}D · ${fmtAge(player.lastSeenSeconds)}`,
                }),
              ]),
              h('span', { class: 'pts', text: player.rank ? `#${player.rank}` : '' }),
            ]),
          );
        }
      } catch (error) {
        summary.textContent = `Local API unreachable: ${error.message}`;
      }
    };

    input.addEventListener('keydown', (event) => {
      if (event.key === 'Enter') search();
    });
    onlineOnly.addEventListener('change', search);

    els.body.append(
      h('div', { class: 'row', style: 'margin-bottom:6px' }, [
        input,
        h('button', { text: 'Search', onclick: search }),
      ]),
      h('div', { class: 'row wrap', style: 'margin-bottom:8px' }, [
        h('label', { class: 'row' }, [onlineOnly, h('span', { class: 'muted', text: 'online only' })]),
        h('button', { text: 'Refresh', onclick: search }),
        h('button', {
          text: 'Sync leaderboard',
          onclick: async (event) => {
            const button = event.currentTarget;
            button.disabled = true;
            try {
              const payload = await api('/players/board', { method: 'POST' });
              setStatus(`Leaderboard synced: ${payload.synced} divers`);
              await search();
            } catch (error) {
              setStatus(`Leaderboard sync failed: ${error.message}`);
            } finally {
              button.disabled = false;
            }
          },
        }),
      ]),
      summary,
      results,
      h('div', { class: 'muted', style: 'margin-top:8px' }, [
        'Online means a client saw that diver recently, not that they are at the keyboard. Opponents, room chatter and the leaderboard are the only sources.',
      ]),
    );
    search();
  }

  function renderDuel() {
    els.body.replaceChildren();
    const toggle = h('input', { type: 'checkbox' });
    toggle.checked = Boolean(settings.rangeFilter);

    const above = h('input', { type: 'range', min: '0', max: '800', step: '25', value: String(settings.rangeAbove) });
    const below = h('input', { type: 'range', min: '0', max: '800', step: '25', value: String(settings.rangeBelow) });
    const aboveLabel = h('b', { text: `+${settings.rangeAbove}` });
    const belowLabel = h('b', { text: `-${settings.rangeBelow}` });
    els.duelRangePreview = h('div', { class: 'muted', style: 'margin:4px 0 8px' });
    els.duelStatus = h('div', { class: 'prompt', text: 'Not in 1 vs 1 right now' });

    const sync = () => {
      settings.rangeFilter = toggle.checked;
      settings.rangeAbove = Math.max(0, Number(above.value) || 0);
      settings.rangeBelow = Math.max(0, Number(below.value) || 0);
      aboveLabel.textContent = `+${settings.rangeAbove}`;
      belowLabel.textContent = `-${settings.rangeBelow}`;
      saveSettings();
      updateDuelStatus();
    };
    toggle.addEventListener('change', () => {
      sync();
      setStatus(settings.rangeFilter ? '1 vs 1 range filter on' : '1 vs 1 range filter off');
    });
    above.addEventListener('input', sync);
    below.addEventListener('input', sync);

    els.body.append(
      h('label', { class: 'row', style: 'margin-bottom:8px' }, [
        h('span', { class: 'muted', text: 'RANGE FILTER' }),
        toggle,
      ]),
      h('div', { class: 'row', style: 'justify-content:space-between' }, [
        h('span', { class: 'muted', text: 'Accept above me' }),
        aboveLabel,
      ]),
      above,
      h('div', { class: 'row', style: 'justify-content:space-between;margin-top:8px' }, [
        h('span', { class: 'muted', text: 'Accept below me' }),
        belowLabel,
      ]),
      below,
      els.duelRangePreview,
      els.duelStatus,
      h('div', { class: 'muted', style: 'margin-top:8px' }, [
        'With the filter on, a match outside your range is cancelled on the pre-start screen by pressing the game\'s own “Leave before it starts” button, which the game treats as no rating change. Five seconds later the helper presses the game\'s own “Find a match” button so you queue again. Nothing is cancelled after the first prompt begins.',
      ]),
    );
    updateDuelStatus();
  }

  function field(label, input) {
    return h('label', { class: 'field' }, [h('span', { text: label }), input]);
  }

  function renderSettings() {
    els.body.replaceChildren();
    const apiBase = h('input', { type: 'text', value: settings.apiBase });
    const token = h('input', { type: 'password', value: settings.indexToken, placeholder: 'optional INDEX_TOKEN' });
    const minBand = h('select', {}, ['low', 'medium', 'high'].map((band) => h('option', { value: band, text: band, selected: settings.minBand === band })));
    const delay = h('input', { type: 'number', min: '300', max: '10000', step: '100', value: String(settings.autoDelayMs) });
    const promptSelector = h('input', { type: 'text', value: settings.promptSelector, placeholder: 'CSS selector for the active prompt' });
    const answerSelector = h('input', { type: 'text', value: settings.answerInputSelector, placeholder: 'CSS selector for the answer box' });
    const submitSelector = h('input', { type: 'text', value: settings.submitSelector, placeholder: 'CSS selector for the submit button' });
    const chatSelector = h('input', { type: 'text', value: settings.chatInputSelector, placeholder: 'CSS selector for the room chat box' });

    els.body.append(
      field('Local API base URL', apiBase),
      field('Index token (only if INDEX_TOKEN is set)', token),
      field('Minimum confidence for AUTO-MODE', minBand),
      field('AUTO-MODE delay (ms)', delay),
      field('Prompt selector', promptSelector),
      field('Answer input selector', answerSelector),
      field('Submit button selector', submitSelector),
      field('Chat input selector', chatSelector),
      h('div', { class: 'row wrap', style: 'margin:8px 0' }, [
        h('button', {
          class: 'primary',
          text: 'Save',
          onclick: () => {
            settings.apiBase = apiBase.value.trim() || DEFAULT_SETTINGS.apiBase;
            settings.indexToken = token.value.trim();
            settings.minBand = minBand.value;
            settings.autoDelayMs = Math.min(Math.max(Number(delay.value) || 1400, 300), 10_000);
            settings.promptSelector = promptSelector.value.trim();
            settings.answerInputSelector = answerSelector.value.trim();
            settings.submitSelector = submitSelector.value.trim();
            settings.chatInputSelector = chatSelector.value.trim();
            saveSettings();
            setStatus('Settings saved');
          },
        }),
        h('button', {
          text: 'Test API',
          onclick: async () => {
            settings.apiBase = apiBase.value.trim() || DEFAULT_SETTINGS.apiBase;
            saveSettings();
            try {
              const health = await api('/health');
              setStatus(`API ok · database ${health.database} · v${health.version}`);
            } catch (error) {
              setStatus(`API unreachable: ${error.message}`);
            }
          },
        }),
        h('button', {
          class: 'danger',
          text: 'Clear local index',
          onclick: async () => {
            await idbClear('prompts');
            await idbClear('pending');
            state.prompts.clear();
            state.pendingCount = 0;
            setStatus('Local index cleared');
            renderSettings();
          },
        }),
      ]),
      h('div', { class: 'muted' }, [
        'AUTO-MODE fills the answer box and submits it. It is off by default; turn it on with the AUTO switch in the title bar.',
      ]),
      h('div', { class: 'muted' }, [
        typeof GM_xmlhttpRequest === 'function'
          ? 'Transport: GM_xmlhttpRequest (bypasses the page CSP and CORS).'
          : 'Transport: fetch only — GM_xmlhttpRequest is unavailable, so a strict page CSP can block the local API.',
      ]),
    );
  }

  // ---------------------------------------------------------------------------
  // Bootstrap
  // ---------------------------------------------------------------------------
  async function bootstrap() {
    buildPanel();
    hookFetch();
    watchChat();
    watchDuelScreen();
    try {
      const count = await loadLocalPrompts();
      await refreshPendingCount();
      setStatus(`Ready · ${count} prompts cached locally`);
    } catch (error) {
      warn('IndexedDB unavailable', error);
      setStatus('IndexedDB unavailable — local index disabled');
    }
    renderStatus();
    renderHelper();
    watchPromptChanges();

    setInterval(() => {
      // Greet a room once its chat bar exists, even before anyone speaks.
      if (settings.chatBot && getChatControls()) {
        scheduleWelcome(chatRoomKey());
      }
      if (!settings.autoMode) return;
      tryAutoAnswer().catch((error) => warn('auto-mode error', error));
    }, 1500);

    setInterval(() => {
      flushUploads().catch(() => undefined);
    }, 20_000);

    // The helper view is refreshed by the fetch hook and by watchPromptChanges, and
    // only when the detected prompt changes, so a visible answer list is not wiped
    // while the player reads it.
  }

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', bootstrap, { once: true });
  } else {
    bootstrap();
  }
})();
