# 阶段 9.7 执行记录：无人机真实飞行记录

## 1. 阶段目标

此前 `uav_route` 同时承担航线档案和运行指标来源，其中 `success_rate`、`avg_flight_time_min` 是静态模拟属性。阶段 9.7 新增 `uav_flight_record` 事实表，用每日真实飞行记录聚合动态航线表现。

静态航线表仍然保留，用于描述航线起终点、距离、风险和载重能力；当某条航线尚无真实飞行记录时，动态统计会回退到静态指标。

## 2. 新增数据链路

```text
delivery_order + uav_route
-> Python 生成 uav_flight_record.csv
-> HDFS /data/low_altitude/ods/uav_flight_record/dt=yyyy-MM-dd/
-> Hive ods_uav_flight_record
-> Hive dwd_uav_flight_record
-> Hive dws_route_day_stats
-> Spark spark_ads_route_efficiency_rank
-> MySQL route_efficiency_rank
-> Spring Boot 航线排行接口
```

## 3. 飞行记录字段

核心字段包括：

| 字段 | 说明 |
| --- | --- |
| `flight_id` | 飞行记录 ID |
| `order_id` | 关联配送订单 |
| `route_id` | 关联航线 |
| `departure_time` | 实际起飞时间 |
| `arrival_time` | 实际抵达时间，失败时可为空 |
| `time_slot` | 时段 |
| `actual_flight_time_min` | 实际飞行耗时 |
| `payload_kg` | 实际载重 |
| `flight_status` | `success`、`failed`、`cancelled` |
| `failure_reason` | 失败原因 |
| `dt` | 分区日期 |

## 4. DWD 与质量治理

`dwd_uav_flight_record` 会清洗以下问题：

- 缺失飞行 ID、订单 ID、航线 ID 或起飞时间。
- 引用不存在的订单或航线。
- 非法时段、状态、耗时和载重。
- 成功飞行缺少抵达时间。
- 成功飞行抵达时间不晚于起飞时间。
- 起飞日期与分区 `dt` 不一致。

`dwd_data_quality_report` 新增规则：

- `FLIGHT_REQUIRED_FIELDS`
- `FLIGHT_REFERENCE_VALIDITY`
- `FLIGHT_VALUE_RANGE`
- `DWD_FLIGHT_RETAINED`

## 5. DWS 动态航线指标

`dws_route_day_stats` 新增：

| 字段 | 说明 |
| --- | --- |
| `flight_count` | 实际飞行次数 |
| `successful_flight_count` | 成功飞行次数 |
| `failed_flight_count` | 失败飞行次数 |
| `metric_source` | 指标来源 |

动态指标口径：

```text
动态成功率 = 成功飞行次数 / 有效飞行次数
动态平均耗时 = 成功飞行的 actual_flight_time_min 平均值
```

`metric_source` 取值：

| 值 | 含义 |
| --- | --- |
| `flight_record` | 使用真实飞行记录聚合指标 |
| `route_static_fallback` | 尚无飞行记录，回退静态航线档案 |

## 6. 涉及文件

- `data-generator/generate_all.py`
- `data-generator/validate_generated_data.py`
- `scripts/hdfs/init_hdfs_dirs.sh`
- `scripts/hdfs/upload_raw_data.sh`
- `hive-sql/ods/01_create_ods_tables.sql`
- `hive-sql/ods/02_repair_ods_partitions.sql`
- `hive-sql/dwd/01_create_dwd_tables.sql`
- `hive-sql/dwd/02_load_dwd_tables.sql`
- `hive-sql/dwd/03_quality_report.sql`
- `hive-sql/dws/01_create_dws_tables.sql`
- `hive-sql/dws/02_load_dws_tables.sql`
- `hive-sql/ads/01_create_ads_tables.sql`
- `hive-sql/ads/02_load_ads_tables.sql`
- `spark-jobs/area_recommendation_job.py`
- `spark-jobs/sync_ads_to_mysql.py`
- `scripts/mysql/init_result_tables.sql`
- `backend/src/main/java/com/lowaltitude/backend/service/AnalysisService.java`

## 7. WSL 执行步骤

在 WSL 中同步本次代码后，进入项目目录：

```bash
cd ~/projects/hadoop_project
chmod +x scripts/hive/check_uav_flight_record.sh
```

重新生成数据。第一次验证建议先使用干净数据：

```bash
cd data-generator
python3 generate_all.py \
  --start-date 2026-05-20 \
  --days 2 \
  --areas 12 \
  --routes 30 \
  --orders-per-day 1000 \
  --controls-per-day 18 \
  --anomaly-rate 0 \
  --output-dir ../data-samples/raw

python3 validate_generated_data.py --input-dir ../data-samples/raw
cd ..
```

上传 HDFS 并重跑 Hive：

```bash
./scripts/hdfs/init_hdfs_dirs.sh
./scripts/hdfs/upload_raw_data.sh
./scripts/hive/run_all_hive.sh
./scripts/hive/check_uav_flight_record.sh
```

验证 Spark、MySQL 和后端：

```bash
./scripts/spark/run_area_recommendation.sh
./scripts/mysql/init_result_tables.sh
./scripts/spark/sync_ads_to_mysql.sh
./scripts/mysql/check_result_tables.sh
./scripts/backend/run_backend.sh
```

后端接口：

```bash
curl "http://localhost:8081/api/routes/efficiency?dt=2026-05-20&limit=10"
```

## 8. 验证预期

执行 `./scripts/hive/check_uav_flight_record.sh` 后：

- `ods_uav_flight_record` 行数大于 0。
- `dwd_uav_flight_record` 行数大于 0。
- 多数有飞行任务的航线 `metric_source = flight_record`。
- 没有飞行任务的航线允许出现 `route_static_fallback`。
- `successful_flight_count + failed_flight_count = flight_count`。

## 9. 后续增强

当前版本按航线和日期聚合真实飞行表现。后续可以继续：

- 增加按时段的航线表现聚合。
- 将天气和空域管制影响关联到每次飞行。
- 在地图中按真实成功率、实际飞行次数和失败原因筛选航线。
- 使用 Spark MLlib 预测飞行耗时或任务成功概率。
