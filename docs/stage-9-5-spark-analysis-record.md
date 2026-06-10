# 阶段 9.5 执行记录：Spark 分析能力增强

## 1. 阶段目标

本阶段目标是增强 Spark 主分析任务，让 9.3 和 9.4 新增的数据能力进入主分析模型。

本阶段聚焦：

```text
Spark dt 参数
Spark SQL 分析表达
空域管制特征
区域推荐评分模型升级
MySQL 同步字段扩展
```

暂不推进：

```text
Spark MLlib 机器学习模型
Spark Structured Streaming
前端地图可视化
```

这些会放到后续 9.x 阶段。

## 2. 当前完成内容

### 2.1 Spark dt 参数

已增强：

```text
spark-jobs/area_recommendation_job.py
scripts/spark/run_area_recommendation.sh
```

新增参数：

```bash
--dt yyyy-MM-dd
```

脚本中可通过环境变量传入：

```bash
DT=2026-05-20 ./scripts/spark/run_area_recommendation.sh
```

如果不传 `DT`，则默认处理全部日期。

### 2.2 空域管制特征接入

Spark 新增读取：

```text
dws_airspace_control_day_stats
```

新增特征：

| 字段 | 说明 |
| --- | --- |
| `airspace_control_count` | 区域当日空域管制次数 |
| `airspace_forbidden_count` | 区域当日禁飞次数 |
| `airspace_control_pressure_score` | 空域管制压力得分 |
| `airspace_safety_score` | 空域安全得分，`100 - control_pressure_score` |

### 2.3 Spark SQL 增强

区域推荐评分逻辑已引入 Spark SQL：

```text
DataFrame API 读取和准备数据
→ TempView
→ Spark SQL 计算区域推荐评分
→ DataFrame 写回 Hive
```

这样项目同时体现：

- PySpark DataFrame API
- Spark SQL
- Hive Metastore 表读写

### 2.4 区域推荐评分模型升级

旧评分：

```text
交通压力 0.35
低空效率 0.30
天气安全 0.20
航线稳定 0.15
```

新评分：

```text
区域推荐评分 =
  交通压力得分 * 0.30
  + 低空配送效率得分 * 0.25
  + 天气安全得分 * 0.15
  + 航线稳定性得分 * 0.15
  + 空域安全得分 * 0.15
```

解释：

- `traffic_pressure_score` 越高，说明地面交通压力越大，越适合低空物流。
- `uav_efficiency_score` 越高，说明低空配送节省时间越明显。
- `weather_safety_score` 越高，说明天气越适合飞行。
- `route_stability_score` 越高，说明航线越稳定。
- `airspace_safety_score` 越高，说明空域管制压力越低。

### 2.5 写表兼容增强

Spark 写 Hive 表时已增强 schema 兼容：

- 如果目标表不存在，则创建表。
- 如果目标表存在且 schema 一致，则写入动态分区。
- 如果 overwrite 模式下目标表 schema 与当前 DataFrame 不一致，则自动重建目标表。

这解决了旧版 `spark_ads_area_recommendation` 没有空域字段时可能出现的写入失败问题。

### 2.6 MySQL 同步字段扩展

已更新：

```text
spark-jobs/sync_ads_to_mysql.py
scripts/mysql/init_result_tables.sql
backend/src/main/java/com/lowaltitude/backend/service/AnalysisService.java
```

MySQL `area_recommendation` 新增字段：

```text
airspace_control_count
airspace_forbidden_count
airspace_control_pressure_score
airspace_safety_score
```

后端区域推荐接口和交通压力接口也会返回这些字段。

## 3. WSL 执行步骤

同步代码：

```bash
cd ~/projects/hadoop_project

cp -r /mnt/c/Users/lin/Desktop/hadoop_project/spark-jobs .
cp -r /mnt/c/Users/lin/Desktop/hadoop_project/scripts .
cp -r /mnt/c/Users/lin/Desktop/hadoop_project/backend .
cp -r /mnt/c/Users/lin/Desktop/hadoop_project/docs .
cp /mnt/c/Users/lin/Desktop/hadoop_project/README.md .
```

处理脚本格式：

```bash
dos2unix scripts/spark/*.sh scripts/mysql/*.sh
chmod +x scripts/spark/*.sh scripts/mysql/*.sh
```

先确认 Hive DWS 表已存在：

```bash
hive --hiveconf hive.execution.engine=mr -e "
USE low_altitude_logistics;
SELECT COUNT(*) FROM dws_area_day_stats;
SELECT COUNT(*) FROM dws_route_day_stats;
SELECT COUNT(*) FROM dws_airspace_control_day_stats;
"
```

全量运行 Spark：

```bash
./scripts/spark/run_area_recommendation.sh
./scripts/spark/check_spark_results.sh
```

按日期运行 Spark：

```bash
DT=2026-05-20 ./scripts/spark/run_area_recommendation.sh
DT=2026-05-20 ./scripts/spark/check_spark_results.sh
```

说明：

- `run_area_recommendation.sh` 使用 `DT` 过滤输入 DWS 数据。
- 指定 `DT` 且使用默认 overwrite 模式时，只替换 Spark ADS 中对应的 `dt` 分区。
- `check_spark_results.sh` 也支持同一个 `DT` 环境变量；如果不传 `DT`，会按 `area_recommend_score` 查看全日期整体 Top 10。

### 3.1 日期过滤问题修复

实际验证时发现：

```bash
DT=2026-05-21 ./scripts/spark/run_area_recommendation.sh
```

任务计算输入已经按 `2026-05-21` 过滤，但任务末尾示例查询没有带 `WHERE dt = ...`，因此打印的是全表 Top 10，可能仍然显示 `2026-05-20` 的高分区域。

已修复：

- Spark 任务末尾展示 SQL 会按 `--dt` 过滤。
- `check_spark_results.sh` 支持 `DT` 过滤。
- 指定 `DT` 且 overwrite 时，仅删除并重写对应分区，避免误影响其他日期。

### 3.2 不指定日期时的展示口径

不指定 `DT` 时，检查结果不再按 `dt` 排序后显示最早日期，而是按：

```sql
ORDER BY area_recommend_score DESC, dt DESC
```

返回全日期整体推荐得分 Top 10。

### 3.3 全日期总体推荐表

已新增 Spark ADS 表：

```text
spark_ads_area_overall_recommendation
```

该表用于恢复 MVP 阶段的宏观分析口径：对不同区域在全部日期范围内的总体表现进行比较。

与日粒度表的关系：

| 表 | 粒度 | 用途 |
| --- | --- | --- |
| `spark_ads_area_recommendation` | `area_id + dt` | 每天的区域推荐结果，适合调度和增量计算 |
| `spark_ads_area_overall_recommendation` | `area_id` | 全部日期总体推荐结果，适合宏观对比和项目展示 |

总体表核心字段：

| 字段 | 说明 |
| --- | --- |
| `start_dt` | 统计起始日期 |
| `end_dt` | 统计结束日期 |
| `day_count` | 覆盖天数 |
| `total_order_count` | 总订单数 |
| `total_uav_available_order_count` | 总低空可配送订单数 |
| `overall_uav_available_ratio` | 总体低空可配送比例 |
| `avg_congestion_index` | 平均拥堵指数 |
| `avg_saved_time_min` | 平均节省时间 |
| `avg_airspace_control_pressure_score` | 平均空域管制压力 |
| `avg_airspace_safety_score` | 平均空域安全得分 |
| `overall_recommend_score` | 总体推荐评分 |
| `overall_recommend_level` | 总体推荐等级 |

说明：

- 不指定 `DT` 全量运行 Spark 时，会生成或刷新总体表。
- 指定 `DT` 按天运行 Spark 时，只更新日粒度分区，不刷新总体表。
- 如果需要让总体表包含最新所有日期，应再执行一次不带 `DT` 的全量 Spark 任务。

如果要同步到 MySQL，需要先重建 MySQL 结果表结构：

```bash
./scripts/mysql/init_result_tables.sh
./scripts/spark/sync_ads_to_mysql.sh
./scripts/mysql/check_result_tables.sh
```

新增 MySQL 表：

```text
area_overall_recommendation
```

新增后端接口：

```text
GET /api/areas/overall-recommendation
```

### 3.4 时段粒度推荐表

已新增 Spark ADS 表：

```text
spark_ads_area_time_slot_recommendation
```

该表用于将 9.4.2 新增的 `dws_area_time_slot_stats` 纳入 Spark 主分析。

粒度：

```text
area_id + dt + time_slot
```

与现有表的关系：

| 表 | 粒度 | 用途 |
| --- | --- | --- |
| `spark_ads_area_recommendation` | `area_id + dt` | 每日区域推荐 |
| `spark_ads_area_overall_recommendation` | `area_id` | 全日期总体区域推荐 |
| `spark_ads_area_time_slot_recommendation` | `area_id + dt + time_slot` | 分时段区域推荐 |

核心字段：

| 字段 | 说明 |
| --- | --- |
| `time_slot` | 时段，例如 `morning_peak`、`evening_peak` |
| `order_count` | 区域时段订单数 |
| `uav_available_order_count` | 区域时段低空可配送订单数 |
| `avg_congestion_index` | 区域时段平均拥堵指数 |
| `avg_saved_time_min` | 区域时段平均节省时间 |
| `airspace_control_count` | 区域时段空域管制次数 |
| `airspace_forbidden_count` | 区域时段禁飞次数 |
| `time_slot_recommend_score` | 时段推荐评分 |
| `time_slot_recommend_level` | 时段推荐等级 |

评分权重与日粒度保持一致：

```text
时段推荐评分 =
  交通压力得分 * 0.30
  + 低空配送效率得分 * 0.25
  + 天气安全得分 * 0.15
  + 航线稳定性得分 * 0.15
  + 空域安全得分 * 0.15
```

说明：

- 交通、订单、天气、空域特征来自 `dws_area_time_slot_stats`。
- 航线稳定性目前使用同日区域航线稳定性补充，后续可在 `uav_flight_record` 加入后升级为时段化航线稳定性。

新增 MySQL 表：

```text
area_time_slot_recommendation
```

新增后端接口：

```text
GET /api/areas/time-slot-recommendation
```

可选参数：

| 参数 | 说明 |
| --- | --- |
| `dt` | 查询日期，默认最新日期 |
| `timeSlot` | 指定时段，不传则返回该日期全部时段 Top N |
| `limit` | 返回条数 |

如果后端已经在运行，建议重新启动后端，让接口使用最新代码。

## 4. 验证重点

Spark 结果表：

```sql
USE low_altitude_logistics;

SELECT
  dt,
  area_id,
  area_name,
  airspace_control_count,
  airspace_forbidden_count,
  airspace_control_pressure_score,
  airspace_safety_score,
  area_recommend_score,
  recommend_level
FROM spark_ads_area_recommendation
ORDER BY area_recommend_score DESC, dt DESC
LIMIT 20;
```

时段推荐表：

```sql
USE low_altitude_logistics;

SELECT
  dt,
  time_slot,
  area_id,
  area_name,
  order_count,
  time_slot_recommend_score,
  time_slot_recommend_level
FROM spark_ads_area_time_slot_recommendation
ORDER BY time_slot_recommend_score DESC, dt DESC
LIMIT 20;
```

总体推荐表：

```sql
USE low_altitude_logistics;

SELECT
  area_id,
  area_name,
  start_dt,
  end_dt,
  day_count,
  total_order_count,
  overall_recommend_score,
  overall_recommend_level
FROM spark_ads_area_overall_recommendation
ORDER BY overall_recommend_score DESC
LIMIT 20;
```

MySQL 结果表：

```sql
USE low_altitude_logistics;

SELECT
  dt,
  area_name,
  airspace_control_count,
  airspace_forbidden_count,
  airspace_control_pressure_score,
  airspace_safety_score,
  area_recommend_score
FROM area_recommendation
ORDER BY dt, area_recommend_score DESC
LIMIT 20;
```

时段推荐接口：

```bash
curl "http://localhost:8081/api/areas/time-slot-recommendation?dt=2026-05-20&timeSlot=morning_peak&limit=10"
```

## 5. 当前边界

本阶段没有做：

1. Spark MLlib 机器学习预测。
2. Spark Structured Streaming 实时分析。
3. 前端地图、热力图、航线连线。
4. 前端暂未展示时段推荐评分。

其中第 4 点可以作为下一步增强：让 Spark 支持按 `time_slot` 分析早高峰、晚高峰和夜间的低空物流适配度。

## 6. 后续建议

下一步可以二选一：

```text
路线 A：继续 Spark，引入 uav_flight_record 或机器学习评分
路线 B：进入前端地图，把区域点位、航线连线、空域管制压力展示出来
```

如果优先增强分析深度，选路线 A。

如果优先增强项目展示效果，选路线 B。
