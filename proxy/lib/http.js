// Общие помощники для всех API-маршрутов (Edge runtime).

export const CONFIRM_PHRASE = "I'm sure, I'm deleting all chat histories!";

export class HttpError extends Error {
  constructor(status, message) {
    super(message);
    this.status = status;
  }
}

export function json(status, body) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { 'Content-Type': 'application/json; charset=utf-8' },
  });
}

// Превращает исключения в JSON-ответы с понятным текстом.
export function route(handler) {
  return async (req) => {
    try {
      return await handler(req);
    } catch (err) {
      if (err instanceof HttpError) return json(err.status, { error: err.message });
      console.error(err);
      return json(500, { error: 'Ошибка сервера' });
    }
  };
}

function safeEqual(a, b) {
  if (typeof a !== 'string' || typeof b !== 'string' || a.length !== b.length) return false;
  let diff = 0;
  for (let i = 0; i < a.length; i++) diff |= a.charCodeAt(i) ^ b.charCodeAt(i);
  return diff === 0;
}

// Пароль приложения (вшит в сборку). Без него сервер не отвечает ни на один маршрут.
export function requireApp(req) {
  const expected = process.env.PROXY_PASSWORD;
  const given = req.headers.get('x-proxy-password') ?? '';
  if (!expected || !safeEqual(given, expected)) {
    throw new HttpError(401, 'Приложение не авторизовано на сервере');
  }
}

export async function readJson(req, maxBytes = 200_000) {
  const raw = await req.text();
  if (raw.length > maxBytes) throw new HttpError(413, 'Слишком большой запрос');
  if (!raw) return {};
  try {
    return JSON.parse(raw);
  } catch {
    throw new HttpError(400, 'Некорректный JSON');
  }
}
