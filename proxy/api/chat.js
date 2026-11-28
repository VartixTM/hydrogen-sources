import { route, requireApp, readJson, HttpError } from '../lib/http.js';
import { currentUser } from '../lib/auth.js';

// Стриминг ответа OpenRouter. Ключ OpenRouter только в переменных окружения Vercel.
// Запрос принимается только от авторизованного пользователя (Bearer-токен сессии).

export const config = { runtime: 'edge', regions: ['fra1'] };

const UPSTREAM_URL = 'https://openrouter.ai/api/v1/chat/completions';
const ALLOWED_MODEL = 'nvidia/nemotron-3.5-super-vl:free';

export default route(async (req) => {
  if (req.method !== 'POST') throw new HttpError(405, 'Method not allowed');
  requireApp(req);

  const apiKey = process.env.OPENROUTER_API_KEY;
  if (!apiKey) throw new HttpError(500, 'Сервер не настроен: нет ключа OpenRouter');

  const user = await currentUser(req);
  if (!user) throw new HttpError(401, 'Нужно войти в аккаунт');

  const body = await readJson(req, 400_000);
  if (body.model !== ALLOWED_MODEL) throw new HttpError(400, 'Модель не разрешена');
  if (!Array.isArray(body.messages) || body.messages.length === 0) {
    throw new HttpError(400, 'messages обязателен');
  }

  let upstream;
  try {
    upstream = await fetch(UPSTREAM_URL, {
      method: 'POST',
      headers: {
        Authorization: `Bearer ${apiKey}`,
        'Content-Type': 'application/json',
        Accept: 'text/event-stream',
        'HTTP-Referer': 'https://github.com/VartixTM/hydrogen-sources',
        'X-Title': 'Hydrogen',
      },
      body: JSON.stringify({ model: ALLOWED_MODEL, messages: body.messages, stream: true }),
    });
  } catch {
    throw new HttpError(502, 'OpenRouter недоступен');
  }

  if (!upstream.ok) throw new HttpError(upstream.status, `Ошибка OpenRouter (${upstream.status})`);

  return new Response(upstream.body, {
    status: 200,
    headers: {
      'Content-Type': 'text/event-stream; charset=utf-8',
      'Cache-Control': 'no-cache, no-transform',
      Connection: 'keep-alive',
    },
  });
});
