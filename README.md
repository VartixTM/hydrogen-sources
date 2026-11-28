# HydrogenChat

iOS-клиент AI-чата на SwiftUI (iOS 15.0+). Работает через OpenRouter, модель `nvidia/nemotron-3.5-super-vl:free`. Стриминг ответа по SSE, Markdown с блоками кода, копирование.

## Как устроен доступ к API

Приложение по умолчанию ходит на **прокси на Vercel**. Ключ OpenRouter лежит только в переменных окружения прокси, в iOS-коде ключа нет.

Режимы выбираются в экране настроек (шестерёнка):

| Режим | Что уходит с устройства | Где хранится секрет |
|---|---|---|
| Прокси (по умолчанию) | Пароль прокси в заголовке `X-Proxy-Password` | Пароль в Keychain, ключ OpenRouter на Vercel |
| Напрямую | API-ключ OpenRouter в `Authorization` | Ключ в Keychain устройства |

### Контракт прокси

Приложение шлёт `POST https://<ваш-проект>.vercel.app/api/chat` с телом
`{"model": "nvidia/nemotron-3.5-super-vl:free", "messages": [...], "stream": true}`
и заголовками `X-Proxy-Password`, `Content-Type: application/json`, `Accept: text/event-stream`.

Прокси должен:
1. Сверить `X-Proxy-Password` с переменной окружения на Vercel, иначе вернуть 401.
2. Добавить `Authorization: Bearer $OPENROUTER_API_KEY` и переслать тело на `https://openrouter.ai/api/v1/chat/completions`.
3. Отдать SSE-поток как есть (без буферизации), с `Content-Type: text/event-stream`.

Адрес прокси задаётся в `HydrogenChat/Services/APIClient.swift` (`proxyURL`). Сейчас стоит заглушка `YOUR-PROJECT.vercel.app`.

## Сборка

Проект описан в `project.yml` (XcodeGen). Сборка локально:

```bash
brew install xcodegen
xcodegen generate
open HydrogenChat.xcodeproj
```

Сборка в CI: GitHub Actions, workflow **Build unsigned IPA** (`.github/workflows/build-ipa.yml`). Запускается **вручную** (Actions → Run workflow). Автозапуска по push нет. Готовый unsigned IPA лежит в артефактах запуска.

## Системный промпт

Текст лежит в `HydrogenChat/Resources/SystemPrompt.swift`. Меняется без правок логики.

## Иконка

Положите PNG в `HydrogenChat/Assets.xcassets/AppIcon.appiconset/` с именами из `Contents.json`. Нужны размеры в пикселях:

| Файл | Размер | Файл | Размер |
|---|---|---|---|
| icon-40.png | 40×40 | icon-120.png | 120×120 |
| icon-60.png | 60×60 | icon-152.png | 152×152 |
| icon-58.png | 58×58 | icon-167.png | 167×167 |
| icon-87.png | 87×87 | icon-180.png | 180×180 |
| icon-80.png | 80×80 | icon-1024.png | 1024×1024 (без прозрачности) |
| icon-20.png | 20×20 | icon-29.png | 29×29 |
| icon-76.png | 76×76 | | |

Иконка 1024×1024 — исходник для App Store. Остальные размеры создаются из неё любым генератором иконок.

## Установка на устройство

1. Скачать `HydrogenChat-unsigned.ipa` из артефактов workflow.
2. Подписать через AltStore, SideStore или ESign.
3. Пароль прокси вшит в сборку, если в репозитории задан секрет `PROXY_PASSWORD` (см. ниже). Ничего вводить не нужно. Если секрета нет, пароль вводится в настройках. В режиме «Напрямую» вводится ключ OpenRouter.

### Секрет PROXY_PASSWORD

GitHub → репозиторий → **Settings → Secrets and variables → Actions → New repository secret**. Имя `PROXY_PASSWORD`, значение: тот же пароль, что в Vercel. CI кодирует его перед сборкой (`scripts/embed_secrets.py`), в репозиторий он не попадает.

Важно: пароль, вшитый в IPA, можно извлечь из приложения. Поэтому пароль должен быть ограничен на стороне прокси (лимиты, при необходимости смена пароля в Vercel и новая сборка).

## Шрифты

В проект добавлены `AnthropicSerif-Bold.ttf` и `AnthropicSerifDisplay-Bold.otf` (`HydrogenChat/Resources/Fonts/`), подключены через `UIAppFonts` в `project.yml`. Используются в `Theme.displayFont` (заголовок) и `Theme.serifBoldFont`. Остальной текст — системные шрифты: SF Pro (интерфейс), New York / serif (текст), SF Mono (код).

Лицензия на шрифты Anthropic нужна для распространения. Если репозиторий публичный, файлы шрифтов из него лучше убрать.

## Структура

```
HydrogenChat/
├── App/            точка входа
├── Models/         ChatMessage
├── ViewModels/     ChatViewModel (стриминг, ошибки, режим)
├── Views/          ChatView, MessageBubble, InputBar, SettingsView, Theme
├── Services/       APIClient (режимы), OpenRouterService (SSE), KeychainManager
├── Markdown/       лёгкий рендерер Markdown и блоков кода
└── Resources/      SystemPrompt.swift
```

## Секреты

В репозитории секретов нет. `.gitignore` исключает `.env`, `Secrets.swift`, сертификаты и профили. Не коммитьте пароль прокси и ключ OpenRouter.
