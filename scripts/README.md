# 脚本目录

本目录用于存放项目运行脚本。

建议分为：

- `hdfs/`：HDFS 目录创建、数据上传脚本
- `hive/`：Hive SQL 执行脚本
- `spark/`：Spark 任务提交脚本
- `mysql/`：MySQL 初始化和结果同步脚本
- `pipeline/`：统一执行入口、环境预检、状态检查和报告生成脚本

## Pipeline 统一入口脚本

Step11.1 和 Step11.2 已提供：

- `pipeline/check_environment.sh`：检查 WSL 中 Hadoop、Hive、Spark、MySQL、Python、Maven、Node 等环境和关键配置文件
- `pipeline/run_full_pipeline.sh`：统一执行完整链路，复用 Step10 Pipeline Orchestrator Skill
- `pipeline/run_status_report.sh`：执行链路状态检查、指标分析和报告生成
- `pipeline/reset_demo_data.sh`：清理演示数据产物，默认只预览不删除
- `pipeline/cleanup_runtime_artifacts.sh`：安全清理旧日志、Python 缓存和明确允许的 HDFS 测试输出
- `pipeline/profile_resources.sh`：生成 HDFS、Hive、MySQL、YARN 和本地资源的性能画像报告
- `pipeline/profile_small_files.sh`：统计 Hive warehouse 表级和分区级文件数量、平均文件大小和小文件风险

在 WSL 项目根目录执行：

```bash
chmod +x scripts/pipeline/*.sh
chmod +x skills/*/scripts/run.sh

./scripts/pipeline/check_environment.sh
PIPELINE_MODE=refresh-existing-data ./scripts/pipeline/run_full_pipeline.sh
./scripts/pipeline/run_status_report.sh
./scripts/pipeline/cleanup_runtime_artifacts.sh
./scripts/pipeline/profile_resources.sh
./scripts/pipeline/profile_small_files.sh
```

如需重置演示数据，先预览：

```bash
./scripts/pipeline/reset_demo_data.sh
```

确认后执行：

```bash
DRY_RUN=false CONFIRM_RESET=true ./scripts/pipeline/reset_demo_data.sh
```

如果只想做语法检查：

```bash
bash -n scripts/pipeline/check_environment.sh
bash -n scripts/pipeline/run_full_pipeline.sh
bash -n scripts/pipeline/run_status_report.sh
bash -n scripts/pipeline/reset_demo_data.sh
bash -n scripts/pipeline/cleanup_runtime_artifacts.sh
bash -n scripts/pipeline/profile_resources.sh
bash -n scripts/pipeline/profile_small_files.sh
```

## HDFS 脚本

阶段 2 已提供：

- `hdfs/init_hdfs_dirs.sh`：初始化 HDFS 项目目录
- `hdfs/upload_raw_data.sh`：将 `data-samples/raw/` 中的 CSV 上传到 HDFS ODS 路径
- `hdfs/list_ods_data.sh`：查看 ODS 数据目录

在 WSL 项目根目录执行：

```bash
chmod +x scripts/hdfs/*.sh
./scripts/hdfs/init_hdfs_dirs.sh
./scripts/hdfs/upload_raw_data.sh
./scripts/hdfs/list_ods_data.sh
```

默认 HDFS 根路径：

```text
/data/low_altitude
```

如需临时修改：

```bash
HDFS_ROOT=/data/your_project ./scripts/hdfs/init_hdfs_dirs.sh
HDFS_ROOT=/data/your_project ./scripts/hdfs/upload_raw_data.sh
```

## Hive 脚本

阶段 3 已提供：

- `hive/run_hive_sql.sh`：执行单个 Hive SQL 文件
- `hive/run_all_hive.sh`：按 ODS、DWD、DWS、ADS 顺序执行完整数仓 SQL
- `hive/check_results_light.sh`：轻量验收，默认不做全表 `COUNT(*)`
- `hive/check_results_deep.sh`：深度验收，包含全表行数统计和更多质量明细

在 WSL 项目根目录执行：

```bash
chmod +x scripts/hive/*.sh
./scripts/hive/run_all_hive.sh
```

`run_all_hive.sh` 默认使用轻量验收：

```bash
CHECK_MODE=light ./scripts/hive/run_all_hive.sh
```

如需深度验收：

```bash
CHECK_MODE=deep ./scripts/hive/run_all_hive.sh
./scripts/hive/check_results_deep.sh
```

如果只执行单个 SQL：

```bash
./scripts/hive/run_hive_sql.sh hive-sql/ods/01_create_ods_tables.sql
```

## MapReduce 脚本

阶段 4 已提供：

- `mapreduce/build_mapreduce.sh`：构建 MapReduce Jar
- `mapreduce/run_area_order_count.sh`：提交区域订单量统计任务
- `mapreduce/show_area_order_count.sh`：查看统计结果

在 WSL 项目根目录执行：

```bash
chmod +x scripts/mapreduce/*.sh
./scripts/mapreduce/build_mapreduce.sh
./scripts/mapreduce/run_area_order_count.sh
```

查看结果：

```bash
./scripts/mapreduce/show_area_order_count.sh
```

## Spark 脚本

阶段 5 已提供：

- `spark/prepare_spark_hive_conf.sh`：复制 Hive 配置到 Spark
- `spark/check_spark_prerequisites.sh`：检查 Spark 读取 Hive 所需配置
- `spark/run_area_recommendation.sh`：提交 Spark 主分析任务
- `spark/check_spark_results.sh`：检查 Spark ADS 表结果
- `spark/spark_run_metrics.sh`：公共 Spark 运行计时器，由提交脚本自动调用
- `spark/run_shuffle_partition_experiment.sh`：对比 `spark.sql.shuffle.partitions` 参数的运行耗时

在 WSL 项目根目录执行：

```bash
chmod +x scripts/spark/*.sh
./scripts/spark/prepare_spark_hive_conf.sh
./scripts/spark/check_spark_prerequisites.sh
./scripts/spark/run_area_recommendation.sh
./scripts/spark/check_spark_results.sh
```

Spark 主分析和 MySQL 同步任务会自动将完整日志和耗时摘要写入：

```text
logs/performance/spark-runs/
```

对比 `shuffle_partitions=4/8/16`：

```bash
DT=2026-05-21 PARTITIONS=4,8,16 REPEAT=1 ./scripts/spark/run_shuffle_partition_experiment.sh
```

实验报告输出到：

```text
logs/performance/spark-experiments/
```

默认使用 YARN client 模式：

```text
SPARK_MASTER=yarn
SPARK_DEPLOY_MODE=client
```

如需使用本地模式调试：

```bash
SPARK_MASTER=local[*] ./scripts/spark/run_area_recommendation.sh
```

阶段 6 还提供 ADS 同步 MySQL 脚本：

```bash
./scripts/spark/sync_ads_to_mysql.sh
```

## MySQL 脚本

阶段 6 已提供：

- `mysql/init_result_tables.sql`：创建 MySQL 结果库用户和结果表
- `mysql/init_result_tables.sh`：执行 MySQL 初始化 SQL
- `mysql/check_result_tables.sh`：检查 MySQL 结果表
- `mysql/check_indexes.sh`：检查 MySQL 结果表索引和核心查询 `EXPLAIN`

在 WSL 项目根目录执行：

```bash
chmod +x scripts/mysql/*.sh
./scripts/mysql/init_result_tables.sh
./scripts/spark/sync_ads_to_mysql.sh
./scripts/mysql/check_result_tables.sh
./scripts/mysql/check_indexes.sh
```

## Backend 脚本

阶段 7 已提供：

- `backend/build_backend.sh`：构建 Spring Boot 后端 Jar
- `backend/run_backend.sh`：启动 Spring Boot 后端
- `backend/check_backend_api.sh`：检查后端接口

在 WSL 项目根目录执行：

```bash
chmod +x scripts/backend/*.sh
./scripts/backend/run_backend.sh
```

另开一个 WSL 终端检查接口：

```bash
./scripts/backend/check_backend_api.sh
```

## Frontend 脚本

阶段 8 已提供：

- `frontend/install_frontend.sh`：安装前端依赖
- `frontend/run_frontend.sh`：启动 Vite 开发服务器
- `frontend/build_frontend.sh`：构建前端静态文件

在 WSL 项目根目录执行：

```bash
chmod +x scripts/frontend/*.sh
./scripts/frontend/install_frontend.sh
./scripts/frontend/run_frontend.sh
```

默认访问：

```text
http://localhost:5173
```
