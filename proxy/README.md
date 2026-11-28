# Hydrogen proxy (Vercel)

Прокси между приложением и OpenRouter. Ключ OpenRouter хранится только в переменных окружения Vercel. Аккаунтов и базы данных нет: чаты хранятся на iPhone.

Root Directory в Vercel: `proxy`.

## Маршрут

| Метод | Путь | Что делает |
|---|---|---|
| POST | `/api/chat` | стриминг ответа OpenRouter (SSE) |

Запрос должен содержать заголовок `X-Proxy-Password` (пароль, вшитый в приложение из секрета GitHub `PROXY_PASSWORD`). Модель разрешена одна: `nvidia/nemotron-3.5-super-vl:free`.

## Настройка

1. Создать проект из репозитория `VartixTM/hydrogen-sources`, Root Directory = `proxy`, Framework = Other.
2. **Settings → Environment Variables**:
   - `OPENROUTER_API_KEY` — ключ OpenRouter (`sk-or-v1-...`)
   - `PROXY_PASSWORD` — тот же пароль, что в секрете GitHub `PROXY_PASSWORD`
3. **Redeploy** после добавления переменных.

Регион функции задан в `api/chat.js`: `fra1`.

## Проверка

```bash
curl -i -X POST https://<project>.vercel.app/api/chat -H "Content-Type: application/json" -H "X-Proxy-Password: <пароль>" -d '{"model":"nvidia/nemotron-3.5-super-vl:free","messages":[{"role":"user","content":"Привет"}]}'
```

Ожидается поток строк `data: {...}`. Без пароля или с неверным паролем будет `401`.

## Безопасность

- Пароль приложения вшит в IPA и может быть извлечён. Он не защищает от злоупотреблений полностью. Реальные лимиты задаются в OpenRouter (бюджет ключа) и при необходимости меняются пароль и новая сборка.
- Rate limiting пока не добавлен.
