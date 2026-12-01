#!/usr/bin/env bash
# Бэкап базы в SQL-файл перед переездом или по расписанию (cron).
# --clean добавляет в дамп команды удаления объектов, чтобы при восстановлении
# не было конфликтов с уже существующими таблицами.
set -euo pipefail

cd "$(dirname "$0")/.."
source .env

mkdir -p dumps
FILE="dumps/${DB_NAME}_$(date +%F_%H-%M).sql"

PGPASSWORD="${DB_PASSWORD}" pg_dump --clean -h 127.0.0.1 -U "${DB_USER}" -d "${DB_NAME}" -f "${FILE}"

echo "Бэкап готов: ${FILE} ($(du -h "${FILE}" | cut -f1))"

# Храним только 7 последних дампов
ls -1t dumps/${DB_NAME}_*.sql | tail -n +8 | xargs -r rm --
