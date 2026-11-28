# Hydrogen backend (Vercel)

Один проект Vercel: прокси OpenRouter, регистрация, вход, сессии и хранение чатов. Все данные пользователей лежат в Postgres (Neon), не в приложении.

Root Directory в Vercel: `proxy`.

## Маршруты

| Метод | Путь | Что делает |
|---|---|---|
| POST | `/api/auth/register` | регистрация: `{username, password}` → `{token, username}` |
| POST | `/api/auth/login` | вход → `{token, username}` |
| POST | `/api/auth/logout` | закрыть сессию (Bearer) |
| GET | `/api/auth/me` | проверка сессии → `{username}` |
| GET | `/api/chats` | список чатов |
| GET | `/api/chats?id=…` | один чат с сообщениями |
| PUT | `/api/chats?id=…` | сохранить чат `{title, messages}` |
| DELETE | `/api/chats?id=…` | удалить чат |
| DELETE | `/api/chats` | удалить все чаты, тело `{"confirm": "I'm sure, I'm deleting all chat histories!"}` |
| POST | `/api/chat` | стриминг ответа OpenRouter (нужен Bearer) |

Все маршруты требуют заголовок `X-Proxy-Password` (пароль, вшитый в приложение). Маршруты чатов и `/api/chat` дополнительно требуют `Authorization: Bearer <token>`.

## Настройка

1. Vercel → проект → **Storage → Create → Neon (Postgres)**, подключить к проекту. Vercel добавит `DATABASE_URL`.
2. Создать таблицы: открыть Query в Storage и выполнить содержимое `proxy/db/schema.sql`.
3. **Settings → Environment Variables**:
   - `OPENROUTER_API_KEY` — ключ OpenRouter (`sk-or-v1-...`)
   - `PROXY_PASSWORD` — тот же пароль, что в секрете GitHub `PROXY_PASSWORD`
4. **Redeploy** после добавления переменных.
5. Регион функций: `fra1` (задан в `api/chat.js`; для остальных маршрутов Vercel выберет по умолчанию, при проблемах с доступом задайте регион в настройках проекта).

## Проверка

```bash
curl -i https://<project>.vercel.app/api/auth/me -H "X-Proxy-Password: <пароль>"
```
Ожидается `401` с текстом «Нужно войти в аккаунт». Без пароля будет `401` «Приложение не авторизовано».

## Безопасность

- Пароли хешируются PBKDF2-SHA256 (100 000 итераций), в базе только хеш.
- Токены сессий хранятся в базе только как SHA-256.
- Пароль приложения вшит в IPA и может быть извлечён. Он не защищает от злоупотреблений, поэтому реальную защиту дают сессии пользователей и лимиты OpenRouter.
- Rate limiting на регистрацию и вход пока не добавлен.
