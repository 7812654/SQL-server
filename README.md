# SQL Server 基础运维实践

## 项目简介
CentOS 7 上用 Docker 运行 SQL Server 2019，完成建库建表、备份恢复、定时备份脚本、
监控指标采集，并整理 SQL Server 基本架构、系统库与 AlwaysOn 概念。

## 目录结构
    SQL-server/
    ├── conf/
    │   └── docker-run.sh
    ├── scripts/
    │   ├── init_db.sql
    │   ├── backup.sh
    │   └── monitor.sh
    ├── backups/
    ├── reports/
    │   └── monitor_report.txt
    ├── README.md
    └── .gitignore

## 快速开始

### 1. 启动容器
    cd /root/SQL-server/conf
    ./docker-run.sh

### 2. 建库建表
    cd /root/SQL-server/scripts
    docker cp init_db.sql sql1:/tmp/init_db.sql
    docker exec sql1 /opt/mssql-tools18/bin/sqlcmd -S localhost -U sa -P 'SQL@Server2024' -l 10 -C -i /tmp/init_db.sql

### 3. 手动备份
    cd /root/SQL-server/scripts
    ./backup.sh PracticeDB

### 4. 监控
    cd /root/SQL-server/scripts
    ./monitor.sh
    cat /root/SQL-server/reports/monitor_report.txt

## 关键配置说明
- 镜像：mcr.microsoft.com/mssql/server:2019-latest（2022 在 CentOS 7 上 CREATE DATABASE 会触发 non-yielding 崩溃）
- 容器内存：--memory 3g + MSSQL_MEMORY_LIMIT_MB=2800
- 数据卷：-v sql1_data:/var/opt/mssql（named volume 隔离存储，避免 overlay2 copy-up 问题）
- 备份文件：容器内 /var/opt/mssql/backup/，由 backup.sh 用 docker cp 拉到宿主机 /root/SQL-server/backups/
- ODBC Driver 18 默认强制加密并验证证书，sqlcmd 需加 -C 信任自签证书，-l 10 控制登录超时

## 备份恢复
- 备份：BACKUP DATABASE ... TO DISK = '/var/opt/mssql/backup/xxx.bak' WITH FORMAT, INIT, STATS = 10
- 还原：先 RESTORE FILELISTONLY 查逻辑名，再 RESTORE DATABASE ... WITH MOVE ... , RECOVERY
- 定时备份：/etc/cron.d/sqlserver-backup 每天 02:00 执行 backup.sh，脚本内检查文件大小 > 0

## 监控指标
### 连接数
sys.dm_exec_sessions 中 is_user_process = 1 的会话数，排除系统后台会话。

### 阻塞
sys.dm_exec_requests 中 blocking_session_id <> 0 的请求，定位阻塞源和被阻塞会话。

### 慢查询
sys.dm_exec_query_stats 按 query_hash 聚合，按平均 CPU 时间排序取 Top 5。

### 数据库大小
sys.master_files 中 size * 8 / 1024 换算为 MB。

## SQL Server 基本架构与系统库
- 数据库引擎是核心；Linux 容器内只跑引擎，SQL Server Agent 默认不启用。
- 数据文件：.mdf 主数据文件、.ldf 事务日志、.ndf 次要数据文件，位于 /var/opt/mssql/data/。
- 系统库：master（实例元数据）、model（新库模板）、msdb（作业与备份历史）、tempdb（临时对象）。

## AlwaysOn 基本概念
- 可用性组包含一个主要副本和一到多个辅助副本，辅助副本可同步或异步提交。
- 支持自动/手动故障转移和读扩展。
- Linux 上完整 AlwaysOn 需要 Pacemaker + Corosync 等集群栈，官方 Docker 镜像不支持 AlwaysOn；
  本项目在单机 Docker 中不搭建 AlwaysOn，仅做概念了解。

## 实践中遇到的问题与解决
1. 宿主机内存只有 1.9G，SQL Server 启动后 OOM 崩溃 → 虚拟机内存扩到 8G。
2. SQL Server 2022 在 CentOS 7 上执行 CREATE DATABASE 触发 non-yielding scheduler（错误 17883）→ 降级到 2019 镜像。
3. ODBC Driver 18 默认验证自签证书导致 SSL 错误 → sqlcmd 加 -C 参数。
4. docker exec -i < init_db.sql 卡住 → 改用 docker cp + sqlcmd -i /tmp/init_db.sql。
5. named volume 下容器内备份宿主机看不到 → backup.sh 里用 docker cp 拉到宿主机。

## 复现步骤
1. 拉取 mcr.microsoft.com/mssql/server:2019-latest
2. 运行 conf/docker-run.sh 启动容器
3. 用 scripts/init_db.sql 建库建表
4. 手动执行 BACKUP/RESTORE 验证闭环
5. 运行 scripts/backup.sh 并配置 cron
6. 运行 scripts/monitor.sh 生成监控报告
