# 阶段 3 执行记录：Hive 数仓建设

## 1. 阶段目标

阶段 3 的目标是基于 HDFS ODS 原始数据，建设 Hive 分层数仓，形成从原始数据到应用结果表的离线分析链路。

本阶段目标链路：

```text
HDFS ODS 原始 CSV
→ Hive ODS 外部表
→ Hive DWD 明细清洗表
→ Hive DWS 汇总统计表
→ Hive ADS 应用结果表
```

## 2. 当前完成内容

已完成 Hive 数仓第一版 SQL 和运行脚本：

| 文件 | 说明 |
| --- | --- |
| `hive-sql/00_create_database.sql` | 创建 Hive 数据库 |
| `hive-sql/ods/01_create_ods_tables.sql` | 创建 ODS 外部表 |
| `hive-sql/ods/02_repair_ods_partitions.sql` | 修复 ODS 分区 |
| `hive-sql/dwd/01_create_dwd_tables.sql` | 创建 DWD 表 |
| `hive-sql/dwd/02_load_dwd_tables.sql` | ODS 到 DWD 清洗加载 |
| `hive-sql/dws/01_create_dws_tables.sql` | 创建 DWS 表 |
| `hive-sql/dws/02_load_dws_tables.sql` | DWD 到 DWS 汇总加载 |
| `hive-sql/ads/01_create_ads_tables.sql` | 创建 ADS 表 |
| `hive-sql/ads/02_load_ads_tables.sql` | DWS 到 ADS 应用结果加载 |
| `hive-sql/99_check_results.sql` | 查询各层行数和样例结果 |
| `scripts/hive/run_hive_sql.sh` | 执行单个 SQL 文件 |
| `scripts/hive/run_all_hive.sh` | 一键执行完整 Hive 数仓流程 |

## 3. 当前技术实现

### 3.1 使用技术

| 技术 | 用途 |
| --- | --- |
| Hive SQL | 建表、清洗、聚合、指标计算 |
| Hive 外部表 | 映射 HDFS ODS 原始 CSV |
| Hive 分区表 | 按 `dt` 管理事实数据 |
| MapReduce 执行引擎 | 执行 Hive INSERT 和聚合任务 |
| Bash | 封装 Hive SQL 执行流程 |

### 3.2 执行引擎选择

当前运行脚本显式使用：

```bash
hive --hiveconf hive.execution.engine=mr
```

原因是本项目环境以 Hadoop + Hive 单机伪分布式为主，不额外安装 Tez。显式使用 MapReduce 可以减少 Hive 3 在本机默认走 Tez 时的兼容问题。

## 4. 数仓分层设计

### 4.1 ODS 层

ODS 层用于映射 HDFS 原始数据。

当前 ODS 表：

| 表名 | 来源路径 | 说明 |
| --- | --- | --- |
| `ods_dim_area` | `/data/low_altitude/ods/dim_area` | 区域维表 |
| `ods_uav_route` | `/data/low_altitude/ods/uav_route` | 航线维表 |
| `ods_traffic_flow` | `/data/low_altitude/ods/traffic_flow` | 交通流事实表 |
| `ods_delivery_order` | `/data/low_altitude/ods/delivery_order` | 配送订单事实表 |
| `ods_weather` | `/data/low_altitude/ods/weather` | 天气事实表 |

事实表使用 `dt` 分区：

```text
dt=2026-05-20
dt=2026-05-21
```

ODS 分区通过：

```sql
MSCK REPAIR TABLE ods_delivery_order;
```

自动发现。

### 4.2 DWD 层

DWD 层用于基础清洗和类型规范。

当前清洗规则包括：

- 过滤空主键。
- 过滤空区域 ID。
- 将负数车流量修正为 0。
- 将拥堵指数限制在 0-10。
- 将优先级限制在 1-5。
- 将天气风险等级限制在 1-5。
- 过滤无效航线。

当前 DWD 表：

```text
dwd_dim_area
dwd_uav_route
dwd_traffic_flow
dwd_delivery_order
dwd_weather
```

### 4.3 DWS 层

DWS 层用于面向分析主题的汇总。

当前 DWS 表：

| 表名 | 粒度 | 说明 |
| --- | --- | --- |
| `dws_area_day_stats` | 区域 + 日期 | 区域订单、拥堵、天气、配送效率汇总 |
| `dws_route_day_stats` | 航线 + 日期 | 航线属性、订单量、成功率、风险汇总 |

### 4.4 ADS 层

ADS 层用于面向后端接口和前端展示。

当前 ADS 表：

| 表名 | 用途 |
| --- | --- |
| `ads_area_recommendation` | 区域低空物流推荐评分 |
| `ads_delivery_mode_compare` | 地面配送与低空配送耗时对比 |
| `ads_route_efficiency_rank` | 航线效率和稳定性排行 |

## 5. 当前核心指标

阶段 3 已在 Hive 中实现以下指标：

| 指标 | 输出表 |
| --- | --- |
| 区域订单量 | `dws_area_day_stats` |
| 低空可配送订单数 | `dws_area_day_stats` |
| 低空可配送订单占比 | `ads_area_recommendation`、`ads_delivery_mode_compare` |
| 区域平均拥堵指数 | `dws_area_day_stats` |
| 区域平均车速 | `dws_area_day_stats` |
| 平均地面配送耗时 | `dws_area_day_stats`、`ads_delivery_mode_compare` |
| 平均低空配送耗时 | `dws_area_day_stats`、`ads_delivery_mode_compare` |
| 平均节省时间 | `dws_area_day_stats`、`ads_delivery_mode_compare` |
| 天气安全得分 | `ads_area_recommendation` |
| 航线稳定性得分 | `ads_area_recommendation`、`ads_route_efficiency_rank` |
| 区域推荐评分 | `ads_area_recommendation` |
| 区域推荐等级 | `ads_area_recommendation` |

## 6. 当前评分逻辑

区域推荐评分：

```text
area_recommend_score =
  traffic_pressure_score * 0.35
  + uav_efficiency_score * 0.30
  + weather_safety_score * 0.20
  + route_stability_score * 0.15
```

推荐等级：

| 分数范围 | 等级 | 说明 |
| --- | --- | --- |
| `score >= 80` | `A` | 高度推荐 |
| `60 <= score < 80` | `B` | 推荐 |
| `40 <= score < 60` | `C` | 谨慎推荐 |
| `score < 40` | `D` | 暂不推荐 |

## 7. WSL 执行步骤

在 WSL 中执行前，先同步 Windows 项目目录中的 Hive SQL 和脚本：

```bash
cd ~/projects/hadoop_project

cp -r /mnt/c/Users/lin/Desktop/hadoop_project/hive-sql .
cp -r /mnt/c/Users/lin/Desktop/hadoop_project/scripts .
cp -r /mnt/c/Users/lin/Desktop/hadoop_project/docs .
cp /mnt/c/Users/lin/Desktop/hadoop_project/README.md .
```

处理脚本换行并添加执行权限：

```bash
dos2unix scripts/hive/*.sh
chmod +x scripts/hive/*.sh
```

确认 Hadoop、YARN、MySQL 可用：

```bash
jps
sudo service mysql status
```

如果 Hadoop 未启动：

```bash
sudo service ssh start
start-dfs.sh
start-yarn.sh
```

如果 MySQL 未启动：

```bash
sudo service mysql start
```

确认阶段 2 数据已经上传：

```bash
hdfs dfs -ls -R /data/low_altitude/ods
```

执行完整 Hive 数仓流程：

```bash
./scripts/hive/run_all_hive.sh
```

如果只想执行某个 SQL：

```bash
./scripts/hive/run_hive_sql.sh hive-sql/ods/01_create_ods_tables.sql
```

## 8. 验证方式

执行完成后，可以进入 Hive：

```bash
hive
```

然后执行：

```sql
USE low_altitude_logistics;
SHOW TABLES;
SHOW PARTITIONS ods_delivery_order;
SELECT COUNT(*) FROM ods_delivery_order;
SELECT COUNT(*) FROM dwd_delivery_order;
SELECT COUNT(*) FROM dws_area_day_stats;
SELECT COUNT(*) FROM ads_area_recommendation;
SELECT dt, area_id, area_name, order_count, area_recommend_score, recommend_level
FROM ads_area_recommendation
ORDER BY area_recommend_score DESC
LIMIT 10;
```

也可以直接执行：

```bash
hive --hiveconf hive.execution.engine=mr -f hive-sql/99_check_results.sql
```

## 9. 当前局限

当前 Hive 数仓第一版仍有以下局限：

1. 表存储格式使用 TEXTFILE，查询性能不如 ORC 或 Parquet。
2. ODS CSV 文件仍保留表头，需要依赖 `skip.header.line.count`。
3. DWD 清洗规则较基础，暂未做复杂异常数据识别。
4. DWS 和 ADS 指标以区域日粒度为主，暂未细化到小时或时段。
5. 当前评分公式为规则模型，尚未引入机器学习。
6. ADS 结果还未同步到 MySQL。
7. 当前没有任务调度系统，依赖脚本手动执行。

## 10. 后续扩展方向

### 10.1 切换 ORC 或 Parquet

后续可以将 DWD、DWS、ADS 表改为 ORC 或 Parquet：

```text
STORED AS ORC
```

增强价值：

- 查询更快。
- 压缩率更高。
- 更适合长期分析。

### 10.2 增强 DWD 清洗

后续可以增加：

- 重复订单去重。
- 异常经纬度处理。
- 异常耗时处理。
- 空值默认策略。
- 数据质量统计表。

### 10.3 增加时段粒度汇总

当前主要是区域日粒度。后续可增加：

```text
dws_area_time_slot_stats
```

用于分析早高峰、晚高峰、夜间等不同时段的低空物流适配度。

### 10.4 ADS 同步 MySQL

下一阶段将把 ADS 结果同步到 MySQL，为 Spring Boot 后端接口提供查询数据。

可选方式：

```text
Spark JDBC 写入 MySQL
Hive 导出 CSV 后 MySQL LOAD DATA
Sqoop 导出
```

MVP 阶段建议优先选择 Spark JDBC 或 MySQL `LOAD DATA`。

## 11. 常见问题

### 11.1 执行 Hive INSERT 报 NoSuchFieldException: parentOffset

如果执行 DWD、DWS 或 ADS 加载 SQL 时出现：

```text
java.lang.NoSuchFieldException: parentOffset
FAILED: Execution Error, return code 2 from org.apache.hadoop.hive.ql.exec.mr.MapRedTask
```

通常说明 Hive 3.1.3 的 MapReduce 任务实际运行在 Java 11 或更高版本上。Hive 3.1.3 的部分序列化逻辑依赖 Java 8 中的内部字段，在 Java 9+ 中会触发反射兼容问题。

日志中的 `java.base` 也是重要线索：

```text
at java.base/java.lang.Class.getDeclaredField
```

解决方式是确保以下三处都指向 JDK 8：

1. 当前 Shell 的 `JAVA_HOME`
2. Hadoop 的 `hadoop-env.sh`
3. Hive 的 `hive-env.sh`

检查当前 Java：

```bash
java -version
echo $JAVA_HOME
readlink -f $(which java)
```

如果不是 Java 8，先切换：

```bash
sudo update-alternatives --config java
sudo update-alternatives --config javac
```

确认 `~/.bashrc`：

```bash
vim ~/.bashrc
```

应包含：

```bash
export JAVA_HOME=/usr/lib/jvm/java-8-openjdk-amd64
export PATH=$JAVA_HOME/bin:$PATH
```

确认 Hadoop 配置：

```bash
vim $HADOOP_HOME/etc/hadoop/hadoop-env.sh
```

应包含：

```bash
export JAVA_HOME=/usr/lib/jvm/java-8-openjdk-amd64
```

确认 Hive 配置：

```bash
vim $HIVE_HOME/conf/hive-env.sh
```

建议包含：

```bash
export HADOOP_HOME=/opt/bigdata/hadoop
export HIVE_CONF_DIR=/opt/bigdata/hive/conf
export JAVA_HOME=/usr/lib/jvm/java-8-openjdk-amd64
```

修改后必须重启 Hadoop，尤其是 YARN。否则 NodeManager 仍可能使用旧 Java 启动容器：

```bash
source ~/.bashrc
stop-yarn.sh
stop-dfs.sh
start-dfs.sh
start-yarn.sh
```

重新确认：

```bash
java -version
hadoop version
hive --version
jps
```

然后重新运行 Hive 数仓脚本：

```bash
./scripts/hive/run_all_hive.sh
```

如果脚本已经创建了一部分表但加载失败，可以直接重跑 `run_all_hive.sh`。当前 SQL 使用 `DROP TABLE IF EXISTS` 和 `INSERT OVERWRITE`，适合开发阶段重复执行。

## 12. 阶段结论

阶段 3 已完成 Hive 数仓第一版设计和 SQL 实现，可以从 HDFS ODS 数据生成 DWD、DWS 和 ADS 分层结果。

下一阶段应进入：

```text
阶段 4：MapReduce 基础统计
```

阶段 4 将实现一个 Hadoop 原生 MapReduce 任务，例如按区域统计订单数量，用于体现 Hadoop 批处理能力。
