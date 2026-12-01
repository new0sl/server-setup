#!/usr/bin/env bash
# Обновление системы и повышение лимитов для большого числа соединений.
# Каждое TCP-соединение занимает файловый дескриптор. Стандартный лимит (1024)
# заканчивается быстро, и приложение начинает рвать соединения.
set -euo pipefail

cd "$(dirname "$0")/.."
source .env

echo "==> Обновление пакетов"
apt update && apt upgrade -y
apt install -y screen ufw

echo "==> Текущий лимит открытых файлов: $(ulimit -n)"

echo "==> Лимит для пользовательских сессий (limits.conf)"
cat > /etc/security/limits.d/99-nofile.conf <<EOF
*    soft nofile ${NOFILE_LIMIT}
*    hard nofile ${NOFILE_LIMIT}
root soft nofile ${NOFILE_LIMIT}
root hard nofile ${NOFILE_LIMIT}
EOF

echo "==> Лимит для сервисов systemd"
mkdir -p /etc/systemd/system.conf.d
cat > /etc/systemd/system.conf.d/99-nofile.conf <<EOF
[Manager]
DefaultLimitNOFILE=${NOFILE_LIMIT}
EOF
systemctl daemon-reexec

echo "==> Расширение диапазона локальных портов для исходящих соединений"
cat > /etc/sysctl.d/99-connections.conf <<EOF
net.ipv4.ip_local_port_range = 1024 65535
fs.file-max = ${NOFILE_LIMIT}
EOF
sysctl --system > /dev/null

echo "==> Базовый firewall: разрешаем только SSH"
ufw allow OpenSSH
ufw --force enable

echo "Готово. Перелогиньтесь и проверьте: ulimit -n (ожидается ${NOFILE_LIMIT})"
