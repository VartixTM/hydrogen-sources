import { db } from '../../lib/db.js';
import { route, json, requireApp, HttpError } from '../../lib/http.js';
import { bearerToken, sha256Hex } from '../../lib/auth.js';

export const config = { runtime: 'edge', regions: ['fra1'] };

export default route(async (req) => {
  if (req.method !== 'POST') throw new HttpError(405, 'Method not allowed');
  requireApp(req);

  const token = bearerToken(req);
  if (token) {
    const sql = db();
    const tokenHash = await sha256Hex(token);
    await sql`DELETE FROM sessions WHERE token_hash = ${tokenHash}`;
  }
  return json(200, { ok: true });
});
