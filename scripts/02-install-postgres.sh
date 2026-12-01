#!/usr/bin/env bash
# Установка PostgreSQL, создание базы и пользователя, настройка под много подключений
# и удалённый доступ только с одного доверенного IP.
set -euo pipefail

cd "$(dirname "$0")/.."
source .env

echo "==> Установка PostgreSQL"
apt install -y postgresql postgresql-contrib
systemctl enable --now postgresql

PG_VERSION=$(ls /etc/postgresql | sort -V | tail -1)
PG_DIR="/etc/postgresql/${PG_VERSION}/main"
echo "==> Найдена версия PostgreSQL: ${PG_VERSION}"

echo "==> Создание базы и пользователя"
sudo -u postgres psql -v ON_ERROR_STOP=1 <<SQL
CREATE USER ${DB_USER} WITH PASSWORD '${DB_PASSWORD}';
CREATE DATABASE ${DB_NAME} OWNER ${DB_USER};
SQL
# Пользователь — владелец только своей базы, без SUPERUSER.

echo "==> Параметры под большое число подключений"
mkdir -p "${PG_DIR}/conf.d"
cp config/postgresql-tuning.conf "${PG_DIR}/conf.d/tuning.conf"
grep -q "^include_dir = 'conf.d'" "${PG_DIR}/postgresql.conf" \
  || echo "include_dir = 'conf.d'" >> "${PG_DIR}/postgresql.conf"

echo "==> Удалённый доступ только для ${ALLOWED_IP}"
echo "listen_addresses = '*'" > "${PG_DIR}/conf.d/listen.conf"
echo "host  ${DB_NAME}  ${DB_USER}  ${ALLOWED_IP}/32  scram-sha-256" >> "${PG_DIR}/pg_hba.conf"
ufw allow from "${ALLOWED_IP}" to any port 5432 proto tcp

systemctl restart postgresql
sudo -u postgres psql -c "SHOW max_connections;"
echo "Готово. Строка подключения: postgres://${DB_USER}:***@<server_ip>:5432/${DB_NAME}"
