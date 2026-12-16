#!/bin/bash
set -euo pipefail

CONTAINER="sql1"
SA_PASSWORD="SQL@Server2024"
REPORT="/root/SQL-server/reports/monitor_report.txt"
SQLCMD="/opt/mssql-tools18/bin/sqlcmd"

mkdir -p "$(dirname "$REPORT")"
exec > >(tee -a "$REPORT") 2>&1

echo "=========================================="
echo "SQL Server Monitor Report"
echo "Time: $(date '+%F %T')"
echo "=========================================="

run() {
    docker exec "$CONTAINER" "$SQLCMD" -S localhost -U sa -P "$SA_PASSWORD" -l 10 -C -W -s "|" -Q "$1"
}

echo ""
echo "--- 1. 当前连接数 ---"
run "SELECT COUNT(*) AS active_user_sessions FROM sys.dm_exec_sessions WHERE is_user_process = 1;"

echo ""
echo "--- 2. 当前阻塞 ---"
run "SELECT r.session_id, r.blocking_session_id, r.wait_type, r.wait_time, r.command
     FROM sys.dm_exec_requests r
     WHERE r.blocking_session_id <> 0;"

echo ""
echo "--- 3. 慢查询 Top 5 ---"
run "SELECT TOP 5 qs.query_hash, SUM(qs.total_worker_time) / SUM(qs.execution_count) AS avg_cpu_time
     FROM sys.dm_exec_query_stats qs
     GROUP BY qs.query_hash
     ORDER BY avg_cpu_time DESC;"

echo ""
echo "--- 4. 数据库大小 ---"
run "SELECT DB_NAME(database_id) AS db_name, SUM(size) * 8 / 1024 AS size_mb
     FROM sys.master_files
     WHERE DB_NAME(database_id) IN ('PracticeDB', 'PracticeDB_Restored')
     GROUP BY database_id;"

echo "=========================================="
echo "Report saved to: $REPORT"
