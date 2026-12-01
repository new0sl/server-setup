# server-setup

Регламент и скрипты для быстрого развёртывания Linux-сервера (Ubuntu/Debian) под приложение с большим числом одновременных сетевых соединений и базой PostgreSQL.

Собрано на основе реального опыта: обслуживание распределённой системы на 5 серверах с более чем 100 000 одновременных сессий (постоянные WebSocket и периодические TCP ping-соединения). Пошаговый регламент сократил развёртывание нового сервера с 3-4 часов до ~30 минут.

## Какие задачи решает

| Проблема | Решение |
|---|---|
| Приложение упирается в лимит открытых файлов, соединения циклически обрываются | Повышение лимита файловых дескрипторов (`nofile`) на уровне системы и systemd |
| PostgreSQL отказывает в подключениях под нагрузкой | Настройка `max_connections` и памяти в `postgresql.conf` |
| Частые переезды между хостинг-провайдерами | Скрипты бэкапа и восстановления через `pg_dump` / `psql` |
| Данные лежат в SQLite на разных машинах | Миграция SQLite → PostgreSQL через `pgloader` |
| Нужно быстро понять, сколько соединений держит процесс | Команды мониторинга в [docs/runbook.md](docs/runbook.md) |

## Структура

```
server-setup/
├── scripts/
│   ├── 01-system-limits.sh      # обновление системы и лимиты соединений
│   ├── 02-install-postgres.sh   # установка и базовая настройка PostgreSQL
│   ├── backup.sh                # бэкап базы
│   ├── restore.sh               # восстановление базы на новом сервере
│   └── migrate-sqlite.sh        # перенос данных из SQLite в PostgreSQL
├── config/
│   └── postgresql-tuning.conf   # параметры PostgreSQL под много подключений
├── docs/
│   └── runbook.md               # запуск приложения, мониторинг, переезд
└── .env.example                 # пример переменных окружения
```

## Быстрый старт

```bash
git clone https://github.com/<username>/server-setup.git
cd server-setup
cp .env.example .env        # заполнить своими значениями
nano .env

sudo bash scripts/01-system-limits.sh
sudo bash scripts/02-install-postgres.sh
```

## Переезд на новый сервер

```bash
# на старом сервере
bash scripts/backup.sh                  # создаёт dumps/<db>_<дата>.sql

# копируем дамп на новый сервер
scp dumps/app_2026-01-01.sql user@NEW_SERVER:/home/user/

# на новом сервере (после 01 и 02)
bash scripts/restore.sh /home/user/app_2026-01-01.sql
```

## Безопасность

- Пароли и адреса хранятся только в `.env`, который исключён из Git (`.gitignore`).
- Удалённый доступ к PostgreSQL открывается только для одного доверенного IP (`ALLOWED_IP`), а не для всего интернета.
- Пользователь приложения получает права только на свою базу, без `SUPERUSER`.
- Рекомендуется вход на сервер по SSH-ключам с отключённым входом по паролю.

## Стек

Linux (Ubuntu / Debian), Bash, PostgreSQL, pgloader, systemd, ufw, screen, ss
