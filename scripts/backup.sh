#!/bin/bash
set -euo pipefail

CONTAINER="sql1"
SA_PASSWORD="SQL@Server2024"
DB_NAME="${1:-PracticeDB}"
BACKUP_DIR="/root/SQL-server/backups"
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
BACKUP_FILE="${DB_NAME}_full_${TIMESTAMP}.bak"
CONTAINER_BACKUP_PATH="/var/opt/mssql/backup/${BACKUP_FILE}"

mkdir -p "$BACKUP_DIR"

echo "[$(date '+%F %T')] Starting backup: ${DB_NAME} -> ${BACKUP_FILE}"

docker exec "$CONTAINER" /opt/mssql-tools18/bin/sqlcmd \
  -S localhost -U sa -P "$SA_PASSWORD" -l 10 -C \
  -Q "BACKUP DATABASE [${DB_NAME}] TO DISK = N'${CONTAINER_BACKUP_PATH}' WITH FORMAT, INIT, NAME = N'${DB_NAME}-Full', STATS = 10;"

# named volume 场景下，容器内备份文件需 docker cp 到宿主机
docker cp "${CONTAINER}:${CONTAINER_BACKUP_PATH}" "${BACKUP_DIR}/${BACKUP_FILE}"

HOST_FILE="${BACKUP_DIR}/${BACKUP_FILE}"
if [ -s "$HOST_FILE" ]; then
    SIZE=$(stat -c%s "$HOST_FILE")
    echo "[$(date '+%F %T')] OK: ${HOST_FILE} (${SIZE} bytes)"
else
    echo "[$(date '+%F %T')] ERROR: backup file missing or empty: ${HOST_FILE}" >&2
    exit 1
fi
