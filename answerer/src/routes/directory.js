import { readFileSync } from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { Router } from 'express';

const here = path.dirname(fileURLToPath(import.meta.url));
const page = readFileSync(path.join(here, '..', 'public', 'index.html'), 'utf8');

export function directoryRoute() {
  const router = Router();

  router.get('/', (_req, res) => {
    res.setHeader('cache-control', 'no-store');
    res.type('html').send(page);
  });

  return router;
}
