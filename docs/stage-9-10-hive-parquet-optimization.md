# 阶段 9.10 执行记录：Hive DWD/DWS/ADS Parquet 表格式优化

## 1. 阶段目标

阶段 9.10 将项目主链路中的明细层、汇总层和分析结果层从 `TEXTFILE` 逐步升级为 `PARQUET`：

- Hive DWD：清洗后的明细数据。
- Hive DWS：面向统计分析的汇总数据。
- Hive ADS：Hive SQL 生成的应用分析结果。
- Spark ADS：Spark 主分析任务生成的应用分析结果。

本阶段不改变业务字段、不改变分区字段、不改变现有分析口径，重点是优化物理存储格式，为后续更大数据量、更多 Spark/Hive 查询和地图分析能力打基础。

## 2. 分层策略

| 分层 | 当前格式 | 原因 |
| --- | --- | --- |
| ODS | `TEXTFILE` | 保留原始 CSV，便于追溯、排查和复现源数据。 |
| DWD | `PARQUET` | 清洗后字段类型稳定，适合列式存储和压缩。 |
| DWS | `PARQUET` | 汇总统计表会被 Hive/Spark 频繁读取，适合提升查询效率。 |
| Hive ADS | `PARQUET` | Hive 生成的分析结果仍属于数仓服务层，应与上游优化保持一致。 |
| Spark ADS | `PARQUET` | Spark 输出结果会被后续同步、接口和前端使用，列式格式更适合继续分析。 |

质量治理表 `dwd_data_quality_report`、`dwd_data_quality_summary` 也一并改为 `PARQUET`。

## 3. 修改内容

### 3.1 DWD 表

以下表从 `STORED AS TEXTFILE` 改为 `STORED AS PARQUET`：

- `dwd_dim_area`
- `dwd_uav_route`
- `dwd_traffic_flow`
- `dwd_delivery_order`
- `dwd_weather`
- `dwd_airspace_control`
- `dwd_uav_flight_record`
- `dwd_data_quality_report`
- `dwd_data_quality_summary`

### 3.2 DWS 表

以下表从 `STORED AS TEXTFILE` 改为 `STORED AS PARQUET`：

- `dws_area_day_stats`
- `dws_route_day_stats`
- `dws_airspace_control_day_stats`
- `dws_area_time_slot_stats`
- `dws_airspace_control_time_slot_stats`

### 3.3 Hive ADS 表

以下 Hive ADS 表从 `STORED AS TEXTFILE` 改为 `STORED AS PARQUET`：

- `ads_area_recommendation`
- `ads_delivery_mode_compare`
- `ads_route_efficiency_rank`

### 3.4 Spark ADS 表

Spark 主分析任务新增 Parquet 默认配置：

```python
spark.conf.set("spark.sql.parquet.compression.codec", "snappy")
spark.conf.set("spark.sql.sources.default", "parquet")
```

Spark ADS 表在全量 `overwrite` 且未指定 `DT` 时，会先删除旧表再用 Parquet 重建，避免已有旧表仍保持 TextFile 格式：

- `spark_ads_area_recommendation`
- `spark_ads_area_time_slot_recommendation`
- `spark_ads_delivery_mode_compare`
- `spark_ads_route_efficiency_rank`
- `spark_ads_area_overall_recommendation`

如果指定 `DT=yyyy-MM-dd` 运行，脚本仍按已有表结构做分区级覆盖，适合后续增量更新。

### 3.5 压缩设置

Hive 建表脚本中加入：

```sql
SET parquet.compression=SNAPPY;
```

Snappy 是 Hadoop/Spark 生态中常见的 Parquet 压缩方式，压缩和解压速度较均衡，适合作为本项目默认选择。

## 4. 涉及文件

- `hive-sql/dwd/01_create_dwd_tables.sql`
- `hive-sql/dwd/03_quality_report.sql`
- `hive-sql/dwd/04_quality_summary.sql`
- `hive-sql/dws/01_create_dws_tables.sql`
- `hive-sql/ads/01_create_ads_tables.sql`
- `spark-jobs/area_recommendation_job.py`
- `hive-sql/99_check_storage_format.sql`
- `scripts/hive/check_storage_format.sh`
- `README.md`
- `docs/project-plan.md`

## 5. WSL 执行步骤

同步代码到 WSL 后，建议从 Hive 主链路开始重跑。因为建表脚本会 `DROP TABLE` 后重新创建表，DWD、DWS、Hive ADS 都需要重新写入：

```bash
cd ~/projects/hadoop_project

chmod +x scripts/hive/check_storage_format.sh

./scripts/hive/run_all_hive.sh
```

随后全量重跑 Spark 主分析任务。注意：为了让 Spark ADS 从旧格式切换到 Parquet，这一步建议先不要指定 `DT`：

```bash
./scripts/spark/run_area_recommendation.sh
```

检查 Hive 与 Spark ADS 的存储格式：

```bash
./scripts/hive/check_storage_format.sh
```

继续验证 Spark 结果和 MySQL 同步：

```bash
./scripts/spark/check_spark_results.sh

./scripts/mysql/init_result_tables.sh
./scripts/spark/sync_ads_to_mysql.sh
./scripts/mysql/check_result_tables.sh
```

如果前后端已经在运行，MySQL 同步后刷新页面即可；如需重启：

```bash
./scripts/backend/run_backend.sh
./scripts/frontend/run_frontend.sh
```

## 6. 验证预期

`./scripts/hive/check_storage_format.sh` 输出中，DWD、DWS、Hive ADS 和已生成的 Spark ADS 表应出现类似：

```text
InputFormat: org.apache.hadoop.hive.ql.io.parquet.MapredParquetInputFormat
OutputFormat: org.apache.hadoop.hive.ql.io.parquet.MapredParquetOutputFormat
Serde Library: org.apache.hadoop.hive.ql.io.parquet.serde.ParquetHiveSerDe
```

`./scripts/hive/run_all_hive.sh` 的结果行数应与升级前保持同一量级。Spark 验证应能继续读取：

- `dws_area_day_stats`
- `dws_route_day_stats`
- `dws_airspace_control_day_stats`
- `dws_area_time_slot_stats`

MySQL 同步结果和前端展示口径不应因为 Parquet 升级发生变化。

## 7. 当前边界

本阶段只做主链路表格式优化，没有做：

- ODS Parquet 化。
- ORC/Parquet 性能对比。
- 分区小文件合并。
- 历史数据保留与迁移脚本。
- HDFS 空间清理策略。

后续如果数据量继续增大，可以再补充小文件治理、分区生命周期管理、HDFS 空间清理和查询性能对比。
