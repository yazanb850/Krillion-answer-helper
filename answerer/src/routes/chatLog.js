import { Router } from 'express';
import { asString, badRequest } from '../errors.js';

export function chatLogRoute({ chatBot }) {
  const router = Router();

  router.post('/chat-log', async (req, res) => {
    const body = req.body ?? {};
    const author = asString(body.author, 'author', { max: 80 });
    const text = asString(body.text, 'text', { max: 400 });
    const roomId = asString(body.roomId, 'roomId', { required: false, max: 80 });
    const lang = asString(body.lang, 'lang', { required: false, max: 32 });
    if (!text.trim()) throw badRequest('text is required');

    const result = await chatBot.handleLine({ author, roomId, text, lang, source: 'userscript' });
    res.status(result.stored ? 201 : 200).json(result);
  });

  return router;
}
