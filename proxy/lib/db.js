import { neon } from '@neondatabase/serverless';

// Подключение к Postgres. DATABASE_URL Vercel добавляет сам при подключении Neon/Postgres.
export function db() {
  const url = process.env.DATABASE_URL;
  if (!url) throw new Error('DATABASE_URL is not set');
  return neon(url);
}
