# Tracker AI

Tracker AI — командный pet/project для управления задачами с игровыми механиками.

Стек проекта:
- **Flutter** — мобильный клиент
- **FastAPI** — backend API
- **PostgreSQL** — база данных
- **Docker Compose** — запуск backend и БД для разработки

Главная цель текущей конфигурации — **чтобы любой участник команды мог быстро поднять проект локально без ручной правки IP в коде**.

---

## Что уже настроено

- backend запускается через Docker
- PostgreSQL запускается через Docker
- API работает с префиксом: `/api/v1`
- авторизация работает через JWT
- Flutter использует централизованный `ApiConfig`
- `baseUrl` передаётся через `--dart-define=API_BASE_URL=...`
- для Android Emulator используется:

```text
http://10.0.2.2:8000/api/v1
```

Это значит, что для запуска на эмуляторе **не нужно вручную менять IP в коде**.

---

## Структура проекта

```text
TrackerAI/
  .gitignore
  README.md

  backend/
    .env
    .env.example
    .dockerignore
    docker-compose.yml
    Dockerfile
    app/
      requirements.txt
      ...

  task_tracker/
    lib/
    android/
    ios/
    pubspec.yaml

  scripts/
    _config.bat
    _config.sh
    backend-up.bat
    backend-down.bat
    backend-logs.bat
    flutter-run-emulator.bat
    backend-up.sh
    backend-down.sh
    backend-logs.sh
    flutter-run-emulator.sh
```

> Если папка Flutter у вас называется не `task_tracker`, исправьте путь в `scripts/_config.bat` и `scripts/_config.sh`.

---

## Что нужно установить

### Для всех участников команды

Установить:
- **Git**
- **Docker Desktop**
- **Flutter SDK**
- **Android Studio**
- **Android SDK + Android Emulator**

Проверить:

```bash
flutter doctor
```

Docker Desktop должен быть **запущен** перед стартом backend.

---

## Первый запуск проекта

### 1. Клонировать репозиторий

```bash
git clone <repo_url>
cd TrackerAI
```

### 2. Создать backend `.env`

Перейдите в папку `backend` и создайте `.env` на основе `.env.example`.

Самый простой вариант:
- скопировать `backend/.env.example`
- переименовать копию в `backend/.env`

Пример содержимого:

```env
APP_NAME=Tracker AI Backend
APP_ENV=development
APP_DEBUG=true
API_V1_PREFIX=/api/v1

DATABASE_URL=postgresql+asyncpg://postgres:postgres@db:5432/tracker_ai

AUTH_MODE=jwt
FIREBASE_PROJECT_ID=
FIREBASE_CREDENTIALS_JSON=

AI_PROVIDER=deepseek
OPENAI_API_KEY=

DEEPSEEK_API_KEY=
DEEPSEEK_BASE_URL=https://api.deepseek.com
DEEPSEEK_MODEL=deepseek-chat

CORS_ORIGINS=["http://localhost:3000","http://localhost:8080","http://127.0.0.1:8000","http://10.0.2.2:8000"]
```

> Для обычной локальной разработки достаточно заполнить только те ключи, которые реально нужны вашему backend.

### 3. Проверить путь к Flutter-проекту

Откройте файл:
- `scripts/_config.bat` — для Windows
- `scripts/_config.sh` — для macOS / Linux / Git Bash

Там должен быть корректный путь к Flutter-папке.

Пример:

#### `scripts/_config.bat`
```bat
@echo off
set "ROOT_DIR=%~dp0.."
set "BACKEND_DIR=%ROOT_DIR%\backend"
set "FLUTTER_DIR=%ROOT_DIR%\task_tracker"
```

#### `scripts/_config.sh`
```sh
#!/usr/bin/env bash

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BACKEND_DIR="$ROOT_DIR/backend"
FLUTTER_DIR="$ROOT_DIR/task_tracker"
```

---

## Быстрый старт для команды

### Windows

Из корня проекта:

#### Поднять backend и базу
```bat
scripts\backend-up.bat
```

#### Посмотреть логи backend
```bat
scripts\backend-logs.bat
```

#### Запустить Flutter на Android Emulator
```bat
scripts\flutter-run-emulator.bat
```

#### Остановить backend и базу
```bat
scripts\backend-down.bat
```

---

### macOS / Linux / Git Bash

Сначала один раз выдать права:

```bash
chmod +x scripts/*.sh
```

Дальше:

#### Поднять backend и базу
```bash
./scripts/backend-up.sh
```

#### Посмотреть логи backend
```bash
./scripts/backend-logs.sh
```

#### Запустить Flutter на Android Emulator
```bash
./scripts/flutter-run-emulator.sh
```

#### Остановить backend и базу
```bash
./scripts/backend-down.sh
```

---

## Рекомендуемый порядок запуска

Для нового участника команды:

### 1. Запустить Docker Desktop

Без этого backend не поднимется.

### 2. Поднять backend и базу

```bat
scripts\backend-up.bat
```

### 3. Проверить, что backend стартовал

Открыть:

```text
http://localhost:8000/docs
```

Если Swagger открывается — backend живой.

### 4. Запустить Android Emulator

Через Android Studio.

### 5. Запустить Flutter

```bat
scripts\flutter-run-emulator.bat
```

---

## Как это работает

### Backend

Скрипт `backend-up`:
- переходит в папку `backend`
- запускает `docker compose up -d --build`
- поднимает PostgreSQL и FastAPI

### Flutter

Скрипт `flutter-run-emulator`:
- переходит в папку Flutter-проекта
- делает `flutter pub get`
- запускает приложение с параметром:

```text
--dart-define=API_BASE_URL=http://10.0.2.2:8000/api/v1
```

Для Android Emulator адрес `10.0.2.2` — это доступ к `localhost` хостовой машины.

---

## Dev workflow для команды

Обычный сценарий работы:

### Запуск дня
```bat
scripts\backend-up.bat
scripts\flutter-run-emulator.bat
```

### Во время разработки
- backend логи при необходимости:

```bat
scripts\backend-logs.bat
```

- Flutter перезапускать обычным `r` / hot reload внутри `flutter run`

### После работы
```bat
scripts\backend-down.bat
```

---

## Если нужен запуск не на эмуляторе

### Android-телефон в одной сети
Для реального устройства `10.0.2.2` не подойдёт.

Тогда приложение нужно запускать с IP компьютера в локальной сети, например:

```bash
flutter run --dart-define=API_BASE_URL=http://192.168.1.100:8000/api/v1
```

### Через `adb reverse`
Если используете USB и `adb reverse`, можно пробросить порт и использовать локальный адрес по вашей схеме разработки.

---

## Что не делаем специально

В проекте сознательно не используются:
- `build_runner`
- `hive_generator`
- изменение Hive-схемы
- большой рефакторинг ради “идеальности”
---

## Частые проблемы

### 1. Docker не находит файлы при сборке
Проверьте:
- `backend/Dockerfile`
- `backend/.dockerignore`
- реальное расположение `requirements.txt`

Если `requirements.txt` лежит в `backend/app/requirements.txt`, Dockerfile должен копировать именно его.

### 2. Не запускается Flutter из скрипта
Проверьте:
- правильный ли `FLUTTER_DIR` в `scripts/_config.*`
- установлен ли Flutter
- проходит ли `flutter doctor`
- запущен ли эмулятор

### 3. Flutter запустился, но API недоступен
Проверьте:
- поднят ли backend
- открывается ли `http://localhost:8000/docs`
- используется ли для эмулятора именно:

```text
http://10.0.2.2:8000/api/v1
```

### 4. Ошибки по зависимостям backend
В проекте уже учтены важные фиксы:
- `python-jose[cryptography]`
- `passlib[bcrypt]==1.7.4`
- `bcrypt==4.0.1`

---

## Минимальная памятка для команды

### Поднять backend
```bat
scripts\backend-up.bat
```

### Запустить Flutter на эмуляторе
```bat
scripts\flutter-run-emulator.bat
```

### Посмотреть backend логи
```bat
scripts\backend-logs.bat
```

### Остановить backend
```bat
scripts\backend-down.bat
```

---

## Итог

Сейчас проект настроен так, чтобы:
- backend и БД поднимались одинаково у всех
- Flutter не требовал ручной замены IP для эмулятора
- новый участник команды мог быстро начать работу
- запуск был максимально простым и предсказуемым
