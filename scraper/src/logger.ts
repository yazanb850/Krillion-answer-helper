type Level = 'debug' | 'info' | 'warn' | 'error';

const RANK: Record<Level, number> = { debug: 10, info: 20, warn: 30, error: 40 };

export interface Logger {
  debug(msg: string, fields?: Record<string, unknown>): void;
  info(msg: string, fields?: Record<string, unknown>): void;
  warn(msg: string, fields?: Record<string, unknown>): void;
  error(msg: string, fields?: Record<string, unknown>): void;
  child(fields: Record<string, unknown>): Logger;
}

function emit(
  threshold: number,
  base: Record<string, unknown>,
  level: Level,
  msg: string,
  fields?: Record<string, unknown>,
): void {
  if (RANK[level] < threshold) return;
  const line = JSON.stringify({
    ts: new Date().toISOString(),
    level,
    msg,
    ...base,
    ...(fields ?? {}),
  });
  if (level === 'error' || level === 'warn') process.stderr.write(`${line}\n`);
  else process.stdout.write(`${line}\n`);
}

export function createLogger(levelName: string = 'info', base: Record<string, unknown> = {}): Logger {
  const threshold = RANK[(levelName as Level) in RANK ? (levelName as Level) : 'info'];
  return {
    debug: (msg, fields) => emit(threshold, base, 'debug', msg, fields),
    info: (msg, fields) => emit(threshold, base, 'info', msg, fields),
    warn: (msg, fields) => emit(threshold, base, 'warn', msg, fields),
    error: (msg, fields) => emit(threshold, base, 'error', msg, fields),
    child: (fields) => createLogger(levelName, { ...base, ...fields }),
  };
}

export const sleep = (ms: number): Promise<void> =>
  new Promise((resolve) => setTimeout(resolve, Math.max(0, ms)));

export class UpstreamError extends Error {
  readonly status: number;
  readonly body: string;

  constructor(message: string, status: number, body = '') {
    super(message);
    this.name = 'UpstreamError';
    this.status = status;
    this.body = body;
  }
}
