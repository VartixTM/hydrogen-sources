# HydrogenChat proxy (Vercel)

Прокси между приложением и OpenRouter. Ключ OpenRouter живёт только на Vercel, в приложении его нет. Приложение присылает пароль в заголовке `X-Proxy-Password`, прокси его проверяет и пересылает запрос в OpenRouter со стримингом.

Эндпоинт: `POST /api/chat`.

## Настройка

1. Vercel → **Add New… → Project**, импортируйте репозиторий `VartixTM/hydrogen-sources`.
2. **Root Directory**: укажите `proxy`. Framework Preset: Other. Build и Output оставьте пустыми.
3. **Environment Variables** (добавить до первого деплоя):
   - `OPENROUTER_API_KEY` — ключ OpenRouter (`sk-or-v1-...`).
   - `PROXY_PASSWORD` — придумайте длинный пароль. Его же введёте в приложении (Настройки → Пароль прокси).
4. **Deploy**. Адрес будет вида `https://<project>.vercel.app`.
5. Итоговый адрес для приложения: `https://<project>.vercel.app/api/chat`. Вставьте его в `HydrogenChat/Services/APIClient.swift` в `proxyURL` (сейчас стоит `YOUR-PROJECT.vercel.app`).

## Проверка через curl

Подставьте свой адрес и пароль:

```bash
curl -N https://<project>.vercel.app/api/chat \
  -H "Content-Type: application/json" \
  -H "X-Proxy-Password: <PROXY_PASSWORD>" \
  -d '{"model":"nvidia/nemotron-3.5-super-vl:free","messages":[{"role":"user","content":"Привет"}]}'
```

Должен прийти поток строк `data: {...}`. Коды ответа:

| Код | Значение |
|---|---|
| 401 | Неверный `X-Proxy-Password` |
| 400 | Модель не разрешена или некорректный JSON |
| 413 | Тело больше 200 KB |
| 429 / 401 / 5xx | Ошибка OpenRouter, код передаётся как есть |
| 500 | Не заданы переменные окружения |

## Что важно

- Разрешена только модель `nvidia/nemotron-3.5-super-vl:free`. Изменить можно в `ALLOWED_MODEL` в `api/chat.js`.
- Ключ OpenRouter не попадает в ответ и в логи.
- Новые переменные окружения действуют только после **Redeploy**.
- Чтобы сменить пароль: поменяйте `PROXY_PASSWORD` на Vercel, сделайте Redeploy и введите новый пароль в приложении.
