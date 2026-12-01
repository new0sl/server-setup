#!/usr/bin/env bash
# Восстановление базы из дампа на новом сервере.
# Использование: bash scripts/restore.sh /path/to/dump.sql
set -euo pipefail

DUMP="${1:?Укажите путь к файлу дампа}"
cd "$(dirname "$0")/.."
source .env

[ -f "${DUMP}" ] || { echo "Файл ${DUMP} не найден"; exit 1; }

echo "==> Восстановление ${DUMP} в базу ${DB_NAME}"
PGPASSWORD="${DB_PASSWORD}" psql -v ON_ERROR_STOP=1 -h 127.0.0.1 -U "${DB_USER}" -d "${DB_NAME}" -f "${DUMP}"

echo "==> Проверка: список таблиц и число строк"
PGPASSWORD="${DB_PASSWORD}" psql -h 127.0.0.1 -U "${DB_USER}" -d "${DB_NAME}" \
  -c "SELECT relname AS table, n_live_tup AS rows FROM pg_stat_user_tables ORDER BY relname;"
