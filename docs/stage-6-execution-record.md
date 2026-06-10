# 阶段 6 执行记录：MySQL 结果库

## 1. 阶段目标

阶段 6 的目标是将 ADS 层分析结果同步到 MySQL，作为后端接口和前端可视化的数据服务层。

本阶段链路：

```text
Hive Spark ADS 表
→ Spark JDBC
→ MySQL 结果表
→ 后端接口查询
```

## 2. 当前完成内容

已完成 MySQL 结果库初始化脚本、Spark JDBC 同步任务和结果检查脚本：

| 文件 | 说明 |
| --- | --- |
| `scripts/mysql/init_result_tables.sql` | 创建 MySQL 结果库用户和结果表 |
| `scripts/mysql/init_result_tables.sh` | 执行 MySQL 初始化 SQL |
| `spark-jobs/sync_ads_to_mysql.py` | PySpark ADS 同步 MySQL 任务 |
| `scripts/spark/sync_ads_to_mysql.sh` | 提交 ADS 同步 MySQL 任务 |
| `scripts/mysql/check_result_tables.sh` | 检查 MySQL 结果表 |

## 3. 当前技术实现

### 3.1 使用技术

| 技术 | 用途 |
| --- | --- |
| MySQL | 存储面向后端查询的结果表 |
| PySpark | 读取 Hive ADS 表并写入 MySQL |
| Spark JDBC | 将 DataFrame 写入 MySQL |
| MySQL Connector/J | Spark 连接 MySQL 的 JDBC Driver |
| Bash | 封装初始化、同步和检查流程 |

### 3.2 为什么使用 Spark JDBC

当前选择 Spark JDBC 作为同步方式，原因是：

- 阶段 5 已经使用 Spark 产出 `spark_ads_*` 表。
- Spark DataFrame 可以直接读取 Hive 表并写入 MySQL。
- 不需要额外安装 Sqoop。
- 适合 MVP 阶段快速打通链路。

可替代方案：

| 方案 | 说明 |
| --- | --- |
| Sqoop export | 经典 Hadoop 生态工具，但需要额外安装配置 |
| Hive 导出 CSV + MySQL LOAD DATA | 简单直接，但中间文件处理较多 |
| 后端定时拉取 Hive | 架构较重，不适合当前阶段 |

## 4. MySQL 结果表设计

当前创建 3 张结果表。

### 4.1 area_recommendation

用途：区域低空物流推荐评分。

核心字段：

| 字段 | 说明 |
| --- | --- |
| `dt` | 日期 |
| `area_id` | 区域 ID |
| `area_name` | 区域名称 |
| `area_type` | 区域类型 |
| `order_count` | 订单量 |
| `uav_available_order_count` | 低空可配送订单数 |
| `uav_available_ratio` | 低空可配送订单占比 |
| `avg_congestion_index` | 平均拥堵指数 |
| `avg_saved_time_min` | 平均节省时间 |
| `area_recommend_score` | 区域推荐评分 |
| `recommend_level` | 推荐等级 |

### 4.2 delivery_mode_compare

用途：地面配送与低空配送效率对比。

核心字段：

| 字段 | 说明 |
| --- | --- |
| `dt` | 日期 |
| `area_id` | 区域 ID |
| `area_name` | 区域名称 |
| `avg_ground_time_min` | 地面平均配送耗时 |
| `avg_uav_time_min` | 低空平均配送耗时 |
| `avg_saved_time_min` | 平均节省时间 |
| `uav_available_ratio` | 低空可配送订单占比 |

### 4.3 route_efficiency_rank

用途：航线效率与稳定性排行。

核心字段：

| 字段 | 说明 |
| --- | --- |
| `dt` | 日期 |
| `route_id` | 航线 ID |
| `start_area_name` | 起点区域 |
| `end_area_name` | 终点区域 |
| `flight_distance_km` | 飞行距离 |
| `avg_flight_time_min` | 平均飞行耗时 |
| `success_rate` | 成功率 |
| `risk_level` | 风险等级 |
| `route_order_count` | 航线订单量 |
| `route_stability_score` | 航线稳定性得分 |

## 5. 同步表映射

| Hive 表 | MySQL 表 |
| --- | --- |
| `spark_ads_area_recommendation` | `area_recommendation` |
| `spark_ads_delivery_mode_compare` | `delivery_mode_compare` |
| `spark_ads_route_efficiency_rank` | `route_efficiency_rank` |

当前同步模式：

```text
overwrite
```

也就是每次同步会覆盖 MySQL 结果表中的旧数据，适合 MVP 开发阶段。

## 6. WSL 执行步骤

在 WSL 中同步项目最新代码：

```bash
cd ~/projects/hadoop_project

cp -r /mnt/c/Users/lin/Desktop/hadoop_project/spark-jobs .
cp -r /mnt/c/Users/lin/Desktop/hadoop_project/scripts .
cp -r /mnt/c/Users/lin/Desktop/hadoop_project/docs .
cp /mnt/c/Users/lin/Desktop/hadoop_project/README.md .
```

处理脚本换行并添加执行权限：

```bash
dos2unix scripts/mysql/*.sh scripts/spark/*.sh
chmod +x scripts/mysql/*.sh scripts/spark/*.sh
```

确认 MySQL、Hadoop、YARN 可用：

```bash
sudo service mysql status
jps
```

如果 MySQL 未启动：

```bash
sudo service mysql start
```

初始化 MySQL 结果库和结果表：

```bash
./scripts/mysql/init_result_tables.sh
```

确认 Spark ADS 表存在：

```bash
./scripts/spark/check_spark_results.sh
```

同步 ADS 到 MySQL：

```bash
./scripts/spark/sync_ads_to_mysql.sh
```

检查 MySQL 结果：

```bash
./scripts/mysql/check_result_tables.sh
```

## 7. 手动验证方式

进入 MySQL：

```bash
mysql -ulow_altitude_app -plow_altitude_app_123 low_altitude_logistics
```

执行：

```sql
SHOW TABLES;

SELECT COUNT(*) FROM area_recommendation;
SELECT COUNT(*) FROM delivery_mode_compare;
SELECT COUNT(*) FROM route_efficiency_rank;

SELECT
    dt,
    area_id,
    area_name,
    order_count,
    ROUND(area_recommend_score, 2) AS area_recommend_score,
    recommend_level
FROM area_recommendation
ORDER BY area_recommend_score DESC
LIMIT 10;
```

## 8. 常见问题

### 8.1 MySQL 用户没有权限

如果 Spark 写 MySQL 时提示权限不足，需要重新执行：

```bash
./scripts/mysql/init_result_tables.sh
```

该脚本会创建用户：

```text
low_altitude_app
```

并授权访问数据库：

```text
low_altitude_logistics
```

### 8.2 Spark 找不到 MySQL Driver

确认：

```bash
ls $HIVE_HOME/lib/mysql-connector-j-8.4.0.jar
```

如果不存在，参考阶段 5 记录安装 MySQL JDBC Driver。

### 8.3 Spark ADS 表不存在

如果同步时报找不到：

```text
spark_ads_area_recommendation
```

说明阶段 5 没有成功完成，先执行：

```bash
./scripts/spark/run_area_recommendation.sh
./scripts/spark/check_spark_results.sh
```

### 8.4 MySQL 结果表行数为 0

优先确认 Hive Spark ADS 表是否有数据：

```bash
./scripts/spark/check_spark_results.sh
```

如果 Hive 表有数据但 MySQL 没有，检查 Spark 同步任务日志。

## 9. 当前局限

当前 MySQL 同步方案是 MVP 版本，存在以下局限：

1. 每次同步使用覆盖模式，不是增量更新。
2. MySQL 用户密码写在脚本默认参数中，后续应改为环境变量或配置文件。
3. 未记录同步批次、同步时间和同步状态。
4. 未做失败重试。
5. 未针对大数据量做 JDBC 分区写入优化。
6. 当前只同步 Spark ADS 表，没有同步 Hive SQL ADS 表。

## 10. 后续扩展方向

### 10.1 增量同步

后续可以按 `dt` 增量同步：

```text
DELETE FROM result_table WHERE dt = ?
INSERT 新分区数据
```

### 10.2 同步批次记录

增加同步日志表：

```text
sync_job_log
```

记录：

- job_name
- start_time
- end_time
- status
- row_count
- error_message

### 10.3 JDBC 写入优化

后续可以增加 Spark JDBC 参数：

```text
batchsize
numPartitions
partitionColumn
lowerBound
upperBound
```

用于更大数据量场景。

### 10.4 使用 Sqoop

如果想更贴近传统 Hadoop 生态，可以增加 Sqoop export 方案作为对照。

## 11. 阶段结论

阶段 6 已完成 ADS 到 MySQL 的结果同步链路。当前项目已经具备：

```text
数据生成
→ HDFS
→ Hive 数仓
→ MapReduce 基础统计
→ Spark 主分析
→ MySQL 结果库
```

下一阶段应进入：

```text
阶段 7：后端接口
```

阶段 7 将使用 Spring Boot 从 MySQL 查询结果表，并提供 REST API 给前端页面使用。

