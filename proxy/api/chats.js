import { db } from '../lib/db.js';
import { route, json, requireApp, readJson, HttpError, CONFIRM_PHRASE } from '../lib/http.js';
import { currentUser } from '../lib/auth.js';

export const config = { runtime: 'edge', regions: ['fra1'] };

// Очищаем сообщения от лишних полей и ограничиваем размер.
function sanitizeMessages(list) {
  if (!Array.isArray(list)) return [];
  return list.slice(0, 500).map((m) => ({
    role: String(m?.role ?? 'user').slice(0, 20),
    text: String(m?.text ?? '').slice(0, 200_000),
    attachmentName: m?.attachmentName ? String(m.attachmentName).slice(0, 255) : null,
    attachmentContent: m?.attachmentContent ? String(m.attachmentContent).slice(0, 200_000) : null,
  }));
}

export default route(async (req) => {
  requireApp(req);
  const user = await currentUser(req);
  if (!user) throw new HttpError(401, 'Нужно войти в аккаунт');

  const sql = db();
  const id = new URL(req.url).searchParams.get('id');

  if (req.method === 'GET') {
    if (id) {
      const rows = await sql`SELECT id, title, messages FROM chats WHERE user_id = ${user.id} AND id = ${id}`;
      if (!rows[0]) throw new HttpError(404, 'Чат не найден');
      return json(200, rows[0]);
    }
    const rows = await sql`
      SELECT id, title, updated_at FROM chats
      WHERE user_id = ${user.id}
      ORDER BY updated_at DESC
      LIMIT 200`;
    return json(
      200,
      rows.map((r) => ({ id: r.id, title: r.title, updatedAt: new Date(r.updated_at).toISOString() })),
    );
  }

  if (req.method === 'PUT') {
    if (!id || id.length > 80) throw new HttpError(400, 'Нужен id чата');
    const body = await readJson(req, 3_000_000);
    const title = String(body.title ?? 'Новый чат').slice(0, 120);
    const messages = sanitizeMessages(body.messages);
    await sql`
      INSERT INTO chats (user_id, id, title, messages, updated_at)
      VALUES (${user.id}, ${id}, ${title}, ${JSON.stringify(messages)}::jsonb, now())
      ON CONFLICT (user_id, id)
      DO UPDATE SET title = EXCLUDED.title, messages = EXCLUDED.messages, updated_at = now()`;
    return json(200, { ok: true });
  }

  if (req.method === 'DELETE') {
    if (id) {
      await sql`DELETE FROM chats WHERE user_id = ${user.id} AND id = ${id}`;
      return json(200, { ok: true });
    }
    // Удаление всех чатов только с точной фразой подтверждения.
    const body = await readJson(req);
    if (body.confirm !== CONFIRM_PHRASE) throw new HttpError(400, 'Фраза подтверждения не совпадает');
    await sql`DELETE FROM chats WHERE user_id = ${user.id}`;
    return json(200, { ok: true });
  }

  throw new HttpError(405, 'Method not allowed');
});
