import { db } from '../../lib/db.js';
import { route, json, requireApp, readJson, HttpError } from '../../lib/http.js';
import { verifyPassword, issueSession } from '../../lib/auth.js';

export const config = { runtime: 'edge', regions: ['fra1'] };

export default route(async (req) => {
  if (req.method !== 'POST') throw new HttpError(405, 'Method not allowed');
  requireApp(req);

  const body = await readJson(req);
  const username = String(body.username ?? '').trim().toLowerCase();
  const password = String(body.password ?? '');

  const sql = db();
  const rows = await sql`SELECT id, username, password_hash FROM users WHERE username = ${username}`;
  const user = rows[0];
  const ok = user && (await verifyPassword(password, user.password_hash));
  if (!ok) throw new HttpError(401, 'Неверный логин или пароль');

  const token = await issueSession(sql, user.id);
  return json(200, { token, username: user.username });
});
