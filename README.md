# Hydrogen

iOS-клиент AI-чата на SwiftUI (iOS 15.0+). Работает через OpenRouter, модель `nvidia/nemotron-3.5-super-vl:free`. Стриминг ответа по SSE, Markdown с блоками кода, копирование.

## Как устроен доступ к API

Приложение ходит только на прокси на Vercel (папка `proxy/`). Ключ OpenRouter лежит на сервере. В приложении вшит только пароль приложения (секрет `PROXY_PASSWORD`). Аккаунтов нет.

Чаты хранятся на iPhone: по одному JSON-файлу на чат в папке **Hydrogen** приложения «Файлы». Удалить все чаты можно во вкладке «Настройки» с подтверждением. Описание прокси: `proxy/README.md`.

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
3. Пароль приложения вшит в сборку из секрета `PROXY_PASSWORD`. Ничего вводить не нужно, входа нет.

### Секрет PROXY_PASSWORD

GitHub → репозиторий → **Settings → Secrets and variables → Actions → New repository secret**. Имя `PROXY_PASSWORD`, значение: тот же пароль, что в Vercel. CI кодирует его перед сборкой (`scripts/embed_secrets.py`), в репозиторий он не попадает.

Важно: пароль, вшитый в IPA, можно извлечь из приложения. Поэтому пароль должен быть ограничен на стороне прокси (лимиты, при необходимости смена пароля в Vercel и новая сборка).

## Шрифты

В проект добавлены `AnthropicSerif-Bold.ttf` и `AnthropicSerifDisplay-Bold.otf` (`HydrogenChat/Resources/Fonts/`), подключены через `UIAppFonts` в `project.yml`. Используются в `Theme.displayFont` (заголовок) и `Theme.serifBoldFont`. Остальной текст — системные шрифты: SF Pro (интерфейс), New York / serif (текст), SF Mono (код).

Лицензия на шрифты Anthropic нужна для распространения. Если репозиторий публичный, файлы шрифтов из него лучше убрать.

## Структура

```
HydrogenChat/
├── App/            точка входа (HydrogenChatApp)
├── Models/         ChatMessage, ChatModels
├── ViewModels/     ChatViewModel (чаты, стриминг)
├── Views/          MainTabView, ChatView, DrawerView, MessageBubble, InputBar, SettingsView, Theme
├── Services/       Backend (сеть), OpenRouterService (SSE), ChatStore (файлы чатов),
│                   AttachmentReader (файлы и фото), EmbeddedSecrets (генерируется в CI)
├── Markdown/       рендерер Markdown и блоков кода
└── Resources/      SystemPrompt.swift
```

## Секреты

В репозитории секретов нет. `.gitignore` исключает `.env`, `Secrets.swift`, сертификаты и профили. Не коммитьте пароль прокси и ключ OpenRouter.
