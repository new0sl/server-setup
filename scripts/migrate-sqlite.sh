#!/usr/bin/env bash
# Перенос данных из SQLite в PostgreSQL через pgloader.
# Использование: bash scripts/migrate-sqlite.sh /path/to/data.sqlite3
set -euo pipefail

SQLITE_FILE="${1:?Укажите путь к файлу SQLite}"
cd "$(dirname "$0")/.."
source .env

command -v pgloader >/dev/null || apt install -y pgloader

LOAD_FILE=$(mktemp --suffix=.load)
cat > "${LOAD_FILE}" <<EOF
LOAD DATABASE
     FROM sqlite://${SQLITE_FILE}
     INTO postgresql://${DB_USER}:${DB_PASSWORD}@127.0.0.1:5432/${DB_NAME}

 WITH include no drop, create tables, create indexes, reset sequences

 SET work_mem to '16MB', maintenance_work_mem to '512 MB';
EOF

pgloader "${LOAD_FILE}"
rm -f "${LOAD_FILE}"

# pgloader кладёт таблицы из SQLite в схему "main"; переносим их в стандартную "public"
PGPASSWORD="${DB_PASSWORD}" psql -h 127.0.0.1 -U "${DB_USER}" -d "${DB_NAME}" <<'SQL'
DO $$
DECLARE t record;
BEGIN
  IF EXISTS (SELECT 1 FROM information_schema.schemata WHERE schema_name = 'main') THEN
    FOR t IN SELECT tablename FROM pg_tables WHERE schemaname = 'main' LOOP
      EXECUTE format('ALTER TABLE main.%I SET SCHEMA public', t.tablename);
    END LOOP;
  END IF;
END $$;
SQL

echo "Миграция завершена"
