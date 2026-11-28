import { db } from '../../lib/db.js';
import { route, json, requireApp, readJson, HttpError } from '../../lib/http.js';
import { hashPassword, issueSession } from '../../lib/auth.js';

export const config = { runtime: 'edge', regions: ['fra1'] };

export default route(async (req) => {
  if (req.method !== 'POST') throw new HttpError(405, 'Method not allowed');
  requireApp(req);

  const body = await readJson(req);
  const username = String(body.username ?? '').trim().toLowerCase();
  const password = String(body.password ?? '');

  if (!/^[a-z0-9_]{3,20}$/.test(username)) {
    throw new HttpError(400, 'Логин: 3–20 символов, латиница, цифры или _');
  }
  if (password.length < 8 || password.length > 200) {
    throw new HttpError(400, 'Пароль: от 8 символов');
  }

  const sql = db();
  const passwordHash = await hashPassword(password);
  let rows;
  try {
    rows = await sql`INSERT INTO users (username, password_hash) VALUES (${username}, ${passwordHash}) RETURNING id, username`;
  } catch (err) {
    // 23505 — нарушение уникальности: логин уже занят.
    if (err?.code === '23505') throw new HttpError(409, 'Такой логин уже занят');
    throw err;
  }

  const token = await issueSession(sql, rows[0].id);
  return json(200, { token, username: rows[0].username });
});
