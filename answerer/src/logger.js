const RANK = { debug: 10, info: 20, warn: 30, error: 40 };
const NAME = { 10: 'debug', 20: 'info', 30: 'warn', 40: 'error' };

function emit(threshold, base, rank, msg, fields) {
  if (rank < threshold) return;
  const level = NAME[rank];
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

export function createLogger(levelName = 'info', base = {}) {
  const threshold = RANK[levelName] ?? RANK.info;
  return {
    debug: (msg, fields) => emit(threshold, base, RANK.debug, msg, fields),
    info: (msg, fields) => emit(threshold, base, RANK.info, msg, fields),
    warn: (msg, fields) => emit(threshold, base, RANK.warn, msg, fields),
    error: (msg, fields) => emit(threshold, base, RANK.error, msg, fields),
    child: (fields) => createLogger(levelName, { ...base, ...fields }),
  };
}

export function errorMessage(error) {
  return error instanceof Error ? error.message : String(error);
}
