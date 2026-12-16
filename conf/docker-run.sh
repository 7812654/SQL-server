#!/bin/bash
# SQL Server 2019 容器启动脚本
# 2022 在 CentOS 7 上执行 CREATE DATABASE 会触发 non-yielding 崩溃，故降级 2019
# named volume 隔离存储，避免 overlay2 copy-up 和宿主机目录权限问题
docker run -d --name sql1 --hostname sql1 \
  -e "ACCEPT_EULA=Y" \
  -e "MSSQL_SA_PASSWORD=SQL@Server2024" \
  -e "MSSQL_PID=Developer" \
  -e "MSSQL_MEMORY_LIMIT_MB=2800" \
  --memory 3g \
  -v sql1_data:/var/opt/mssql \
  -p 1433:1433 \
  mcr.microsoft.com/mssql/server:2019-latest
