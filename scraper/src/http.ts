import { sleep, UpstreamError, type Logger } from './logger.js';

export interface DealPrompt {
  id: string;
  text: string;
  level?: number;
}

export interface Deal {
  prompts: DealPrompt[];
  tickets: Record<string, string>;
  lap?: number;
}

export interface Bank {
  answers: Array<[number, string]>;
}

export interface ClientOptions {
  baseUrl: string;
  minIntervalMs: number;
  maxRetries: number;
  maxWaitSeconds: number;
  userAgent: string;
  logger: Logger;
}

/**
 * Spaces requests out. Each caller reserves the next free time slot, so
 * concurrent callers cannot bunch up.
 */
export class RateGate {
  private nextAt = 0;

  constructor(private readonly intervalMs: number) {}

  async wait(): Promise<void> {
    const now = Date.now();
    const slot = Math.max(now, this.nextAt);
    this.nextAt = slot + this.intervalMs;
    const delay = slot - now;
    if (delay > 0) await sleep(delay + Math.floor(Math.random() * 80));
  }
}

function backoffMs(attempt: number, floorMs = 1000, capMs = 60_000): number {
  const base = Math.min(capMs, floorMs * 2 ** Math.max(0, attempt - 1));
  return Math.floor(base * (0.7 + Math.random() * 0.6));
}

const STATUS_TIMEOUT_MS = 30_000;
const MAX_425_STREAK = 12;

export class KrillionClient {
  private readonly gate: RateGate;
  private readonly logger: Logger;
  readonly counters = {
    requests: 0,
    rateLimited: 0,
    retries: 0,
    byStatus: {} as Record<string, number>,
  };

  constructor(private readonly options: ClientOptions) {
    this.gate = new RateGate(options.minIntervalMs);
    this.logger = options.logger;
  }

  private async readWaitMs(res: Response): Promise<number> {
    const retryAfter = Number(res.headers.get('retry-after'));
    try {
      const body = (await res.json()) as { wait?: unknown };
      if (typeof body.wait === 'number' && Number.isFinite(body.wait) && body.wait > 0) {
        return body.wait;
      }
    } catch {
      // Body was not JSON; fall through to headers.
    }
    if (Number.isFinite(retryAfter) && retryAfter > 0) return retryAfter * 1000;
    return 65_000;
  }

  private async requestJson<T>(
    pathname: string,
    init: { method?: 'GET' | 'POST'; body?: unknown } = {},
  ): Promise<T> {
    const url = `${this.options.baseUrl}${pathname}`;
    let attempt = 0;
    let rateLimitStreak = 0;

    for (;;) {
      await this.gate.wait();
      this.counters.requests += 1;

      let res: Response;
      try {
        res = await fetch(url, {
          method: init.method ?? 'GET',
          headers: {
            accept: 'application/json',
            'user-agent': this.options.userAgent,
            referer: `${this.options.baseUrl}/krillion`,
            origin: this.options.baseUrl,
            ...(init.body === undefined ? {} : { 'content-type': 'application/json' }),
          },
          body: init.body === undefined ? undefined : JSON.stringify(init.body),
          signal: AbortSignal.timeout(STATUS_TIMEOUT_MS),
        });
      } catch (error) {
        if (attempt >= this.options.maxRetries) {
          throw new Error(
            `network error calling ${pathname}: ${error instanceof Error ? error.message : String(error)}`,
          );
        }
        attempt += 1;
        this.counters.retries += 1;
        const delay = backoffMs(attempt);
        this.logger.warn('network error, retrying', { pathname, attempt, delay });
        await sleep(delay);
        continue;
      }

      const statusKey = String(res.status);
      this.counters.byStatus[statusKey] = (this.counters.byStatus[statusKey] ?? 0) + 1;

      // The API tells us exactly how long to wait when it throttles.
      if (res.status === 425) {
        const waitMs = await this.readWaitMs(res);
        rateLimitStreak += 1;
        this.counters.rateLimited += 1;
        if (rateLimitStreak > MAX_425_STREAK) {
          throw new UpstreamError(
            `throttled ${rateLimitStreak} times in a row on ${pathname}`,
            425,
          );
        }
        if (waitMs / 1000 > this.options.maxWaitSeconds) {
          throw new UpstreamError(
            `server asked for a ${Math.round(waitMs / 1000)}s wait, above SCRAPER_MAX_WAIT_SECONDS`,
            425,
          );
        }
        const jitter = 500 + Math.floor(Math.random() * 1500);
        this.logger.warn('throttled, obeying wait', {
          pathname,
          waitSeconds: Math.round(waitMs / 1000),
        });
        await sleep(waitMs + jitter);
        continue;
      }

      if (res.status === 429 || res.status >= 500) {
        if (attempt >= this.options.maxRetries) {
          const body = await res.text().catch(() => '');
          throw new UpstreamError(`HTTP ${res.status} from ${pathname}`, res.status, body.slice(0, 500));
        }
        attempt += 1;
        this.counters.retries += 1;
        const retryAfter = Number(res.headers.get('retry-after'));
        const delay = backoffMs(
          attempt,
          Number.isFinite(retryAfter) && retryAfter > 0 ? retryAfter * 1000 : 1000,
        );
        this.logger.warn('upstream error, retrying', { pathname, status: res.status, attempt, delay });
        await sleep(delay);
        continue;
      }

      const text = await res.text();
      if (!res.ok) {
        throw new UpstreamError(`HTTP ${res.status} from ${pathname}`, res.status, text.slice(0, 500));
      }
      try {
        return JSON.parse(text) as T;
      } catch {
        throw new UpstreamError(`response from ${pathname} was not JSON`, res.status, text.slice(0, 300));
      }
    }
  }

  /** Total number of prompts in the bank. */
  async promptCount(): Promise<number> {
    const body = await this.requestJson<{ count?: unknown }>('/api/krillion/deal');
    if (typeof body.count !== 'number' || !Number.isFinite(body.count)) {
      throw new UpstreamError('deal endpoint did not return a numeric count', 200, JSON.stringify(body).slice(0, 200));
    }
    return body.count;
  }

  /** Deal a fresh set of prompts together with one-time answer tickets. */
  async deal(mode: 'classic' | 'endless' = 'classic'): Promise<Deal> {
    const body = await this.requestJson<Partial<Deal>>('/api/krillion/deal', {
      method: 'POST',
      body: { mode },
    });
    if (!Array.isArray(body.prompts) || body.prompts.length === 0) {
      throw new UpstreamError('deal returned no prompts', 200, JSON.stringify(body).slice(0, 300));
    }
    const prompts: DealPrompt[] = [];
    for (const raw of body.prompts) {
      if (!raw || typeof raw.id !== 'string' || typeof raw.text !== 'string') {
        throw new UpstreamError('deal returned a malformed prompt', 200, JSON.stringify(raw).slice(0, 200));
      }
      prompts.push({
        id: raw.id,
        text: raw.text,
        ...(typeof raw.level === 'number' ? { level: raw.level } : {}),
      });
    }
    const tickets: Record<string, string> = {};
    for (const [promptId, ticket] of Object.entries(body.tickets ?? {})) {
      if (typeof ticket === 'string') tickets[promptId] = ticket;
    }
    return { prompts, tickets, ...(typeof body.lap === 'number' ? { lap: body.lap } : {}) };
  }

  /** The full answer bank for one prompt, in tier order. */
  async answers(promptId: string, ticket: string): Promise<Bank> {
    const query = new URLSearchParams({ prompt: promptId, ticket });
    const body = await this.requestJson<{ answers?: unknown }>(`/api/krillion/answers?${query}`);
    if (!Array.isArray(body.answers) || body.answers.length === 0) {
      throw new UpstreamError(
        `empty answer bank for ${promptId}`,
        200,
        JSON.stringify(body).slice(0, 200),
      );
    }
    const answers: Array<[number, string]> = [];
    for (const entry of body.answers) {
      if (!Array.isArray(entry) || entry.length < 2) continue;
      const [tier, text] = entry;
      if (typeof tier !== 'number' || !Number.isInteger(tier) || tier < 0 || tier > 5) continue;
      if (typeof text !== 'string' || text.trim() === '') continue;
      answers.push([tier, text.trim()]);
    }
    if (answers.length === 0) {
      throw new UpstreamError(`answer bank for ${promptId} had no usable rows`, 200);
    }
    return { answers };
  }

  /** Per-prompt answer spread (how many players picked each point tier). */
  async spread(promptIds: string[]): Promise<Record<string, Record<string, number>>> {
    if (promptIds.length === 0) return {};
    if (promptIds.length > 100) throw new Error('spread accepts at most 100 ids per call');
    const query = new URLSearchParams({ v: '2', ids: promptIds.join(',') });
    const body = await this.requestJson<{ counts?: unknown }>(`/api/krillion/spread?${query}`);
    const counts: Record<string, Record<string, number>> = {};
    if (body.counts && typeof body.counts === 'object') {
      for (const [promptId, raw] of Object.entries(body.counts as Record<string, unknown>)) {
        if (!raw || typeof raw !== 'object') continue;
        const normalized: Record<string, number> = {};
        for (const [points, value] of Object.entries(raw as Record<string, unknown>)) {
          if (typeof value === 'number' && Number.isFinite(value)) normalized[points] = value;
        }
        counts[promptId] = normalized;
      }
    }
    return counts;
  }
}
