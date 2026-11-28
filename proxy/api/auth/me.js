import { route, json, requireApp, HttpError } from '../../lib/http.js';
import { currentUser } from '../../lib/auth.js';

export const config = { runtime: 'edge', regions: ['fra1'] };

export default route(async (req) => {
  if (req.method !== 'GET') throw new HttpError(405, 'Method not allowed');
  requireApp(req);

  const user = await currentUser(req);
  if (!user) throw new HttpError(401, 'Нужно войти в аккаунт');
  return json(200, { username: user.username });
});
