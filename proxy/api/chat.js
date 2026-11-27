// Vercel Edge Function: прокси между приложением HydrogenChat и OpenRouter.
// Ключ OpenRouter хранится только в переменных окружения Vercel.
// Приложение присылает пароль в заголовке X-Proxy-Password.
//
// Переменные окружения (Vercel → Settings → Environment Variables):
//   OPENROUTER_API_KEY  — ключ OpenRouter (sk-or-v1-...)
//   PROXY_PASSWORD      — пароль, который введён в приложении (Настройки → Пароль прокси)

// Регион Франкфурт (fra1). Меняет только место выполнения функции.
// Указан, потому что с ним прокси стабильно доступен из Польши.
export const config = { runtime: 'edge', regions: ['fra1'] };

const UPSTREAM_URL = 'https://openrouter.ai/api/v1/chat/completions';
const ALLOWED_MODEL = 'nvidia/nemotron-3.5-super-vl:free';
const MAX_BODY_BYTES = 200_000; // 200 KB — защита от больших тел запросов

function json(status, message) {
  return new Response(JSON.stringify({ error: message }), {
    status,
    headers: { 'Content-Type': 'application/json' },
  });
}

// Сравнение строк за постоянное время, чтобы не утекал пароль по времени ответа.
function safeEqual(a, b) {
  if (typeof a !== 'string' || typeof b !== 'string') return false;
  if (a.length !== b.length) return false;
  let diff = 0;
  for (let i = 0; i < a.length; i++) diff |= a.charCodeAt(i) ^ b.charCodeAt(i);
  return diff === 0;
}

export default async function handler(req) {
  if (req.method !== 'POST') {
    return json(405, 'Method not allowed');
  }

  const expectedPassword = process.env.PROXY_PASSWORD;
  const apiKey = process.env.OPENROUTER_API_KEY;
  if (!expectedPassword || !apiKey) {
    return json(500, 'Server is not configured');
  }

  const password = req.headers.get('x-proxy-password') ?? '';
  if (!safeEqual(password, expectedPassword)) {
    return json(401, 'Unauthorized');
  }

  const raw = await req.text();
  if (raw.length > MAX_BODY_BYTES) {
    return json(413, 'Payload too large');
  }

  let body;
  try {
    body = JSON.parse(raw);
  } catch {
    return json(400, 'Invalid JSON');
  }

  // Разрешаем только одну модель, чтобы прокси нельзя было использовать для чего угодно.
  if (body.model !== ALLOWED_MODEL) {
    return json(400, 'Model not allowed');
  }
  if (!Array.isArray(body.messages) || body.messages.length === 0) {
    return json(400, 'messages is required');
  }
  body.stream = true;

  let upstream;
  try {
    upstream = await fetch(UPSTREAM_URL, {
      method: 'POST',
      headers: {
        Authorization: `Bearer ${apiKey}`,
        'Content-Type': 'application/json',
        Accept: 'text/event-stream',
        'HTTP-Referer': 'https://github.com/VartixTM/hydrogen-sources',
        'X-Title': 'HydrogenChat',
      },
      body: JSON.stringify(body),
    });
  } catch {
    return json(502, 'Upstream unreachable');
  }

  // Ошибки OpenRouter (401/429 и т.д.) отдаём как есть, чтобы приложение показало нужный алерт.
  if (!upstream.ok) {
    return json(upstream.status, `Upstream error ${upstream.status}`);
  }

  // Стримим SSE без буферизации.
  return new Response(upstream.body, {
    status: 200,
    headers: {
      'Content-Type': 'text/event-stream; charset=utf-8',
      'Cache-Control': 'no-cache, no-transform',
      Connection: 'keep-alive',
    },
  });
}
