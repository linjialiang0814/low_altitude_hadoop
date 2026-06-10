# 阶段 5 执行记录：Spark 主分析任务

## 1. 阶段目标

阶段 5 的目标是使用 Spark 完成项目核心多源数据分析，体现 Spark 在多表关联、指标计算和复杂评分模型中的主力计算作用。

本阶段采用 PySpark 读取 Hive DWS 层数据，计算并输出 Spark 版本的 ADS 结果表：

```text
Hive DWS 汇总表
→ Spark 多源分析
→ Spark ADS 结果表
```

## 2. 当前完成内容

已完成 Spark 主分析任务和运行脚本：

| 文件 | 说明 |
| --- | --- |
| `spark-jobs/area_recommendation_job.py` | PySpark 主分析任务 |
| `spark-jobs/README.md` | Spark 模块说明 |
| `scripts/spark/prepare_spark_hive_conf.sh` | 将 Hive 配置复制到 Spark |
| `scripts/spark/run_area_recommendation.sh` | 提交 Spark 主分析任务 |
| `scripts/spark/check_spark_results.sh` | 检查 Spark ADS 结果 |

## 3. 当前技术实现

### 3.1 使用技术

| 技术 | 用途 |
| --- | --- |
| PySpark | 实现 Spark 主分析任务 |
| Spark SQL / DataFrame API | 读取 Hive 表、关联数据、计算指标 |
| Hive Metastore | 管理输入表和输出表元数据 |
| YARN | 调度 Spark 任务 |
| HDFS | 存储 Hive 表数据和 Spark 结果 |
| Bash | 封装 Spark 提交和结果检查脚本 |

### 3.2 为什么使用 PySpark

当前优先使用 PySpark，而不是 Scala 或 Java，原因是：

- 开发速度快。
- 和前面的 Python 数据生成模块语言一致。
- DataFrame API 适合表达多表关联和指标计算。
- 对 MVP 来说部署和代码量更轻。

后续如果需要更贴近企业生产环境，可以再改为 Scala Spark。

## 4. 输入与输出

### 4.1 输入表

当前 Spark 任务读取 Hive 阶段已生成的 DWS 表：

| 输入表 | 说明 |
| --- | --- |
| `dws_area_day_stats` | 区域日粒度订单、拥堵、天气、配送效率汇总 |
| `dws_route_day_stats` | 航线日粒度航线属性、订单量、成功率、风险汇总 |

选择读取 DWS 而不是 ODS 的原因：

```text
ODS/DWD 清洗和基础汇总已经由 Hive 阶段完成。
Spark 阶段聚焦主分析、评分和应用结果产出。
```

### 4.2 输出表

当前 Spark 任务输出 3 张 Hive 表：

| 输出表 | 用途 |
| --- | --- |
| `spark_ads_area_recommendation` | Spark 版本区域低空物流推荐评分 |
| `spark_ads_delivery_mode_compare` | Spark 版本配送方式对比 |
| `spark_ads_route_efficiency_rank` | Spark 版本航线效率排行 |

输出表使用 `dt` 分区。

表名使用 `spark_ads_*` 前缀，避免覆盖阶段 3 的 Hive SQL ADS 表。

## 5. 核心计算逻辑

### 5.1 航线稳定性得分

```text
route_stability_score =
  success_rate * 70
  + (1 - (risk_level - 1) / 4) * 30
```

说明：

- `success_rate` 越高，得分越高。
- `risk_level` 范围为 1-5，风险越低，得分越高。

### 5.2 交通压力得分

```text
traffic_pressure_score =
  min(avg_congestion_index / 10 * 100, 100)
```

说明：

- 拥堵指数范围 0-10。
- 得分越高，表示地面交通压力越大，越适合引入低空物流。

### 5.3 低空配送效率得分

```text
uav_efficiency_score =
  min(max(avg_saved_time_min, 0) / 30 * 100, 100)
```

说明：

- 平均节省时间越多，得分越高。
- 默认节省 30 分钟及以上为满分。

### 5.4 天气安全得分

```text
weather_safety_score =
  (1 - (avg_weather_risk_level - 1) / 4) * 100
```

说明：

- 天气风险等级 1 对应 100 分。
- 天气风险等级 5 对应 0 分。

### 5.5 区域推荐评分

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
dos2unix scripts/spark/*.sh
chmod +x scripts/spark/*.sh
```

确认 Hadoop、YARN、Hive 数据已经可用：

```bash
jps
hive --hiveconf hive.execution.engine=mr -e "USE low_altitude_logistics; SHOW TABLES; SELECT COUNT(*) FROM dws_area_day_stats;"
```

准备 Spark 读取 Hive Metastore 所需配置：

```bash
./scripts/spark/prepare_spark_hive_conf.sh
./scripts/spark/check_spark_prerequisites.sh
```

提交 Spark 主分析任务：

```bash
./scripts/spark/run_area_recommendation.sh
```

检查 Spark ADS 结果：

```bash
./scripts/spark/check_spark_results.sh
```

## 7. 运行模式

默认使用 YARN client 模式：

```text
SPARK_MASTER=yarn
SPARK_DEPLOY_MODE=client
```

如果只是本地调试，可以使用：

```bash
SPARK_MASTER=local[*] ./scripts/spark/run_area_recommendation.sh
```

如果使用 YARN 模式，可以在 Windows 浏览器访问：

```text
http://localhost:8088
```

查看 Spark Application。

## 8. 验证方式

### 8.1 使用检查脚本

```bash
./scripts/spark/check_spark_results.sh
```

预期能看到：

```text
spark_ads_area_recommendation
spark_ads_delivery_mode_compare
spark_ads_route_efficiency_rank
```

以及各表行数。

### 8.2 手动 Hive 查询

```sql
USE low_altitude_logistics;

SELECT COUNT(*) FROM spark_ads_area_recommendation;
SELECT COUNT(*) FROM spark_ads_delivery_mode_compare;
SELECT COUNT(*) FROM spark_ads_route_efficiency_rank;

SELECT
  dt,
  area_id,
  area_name,
  order_count,
  area_recommend_score,
  recommend_level
FROM spark_ads_area_recommendation
ORDER BY area_recommend_score DESC
LIMIT 10;
```

## 9. 常见问题

### 9.1 Spark 找不到 Hive 表

如果 Spark 报找不到 `dws_area_day_stats` 或数据库为空，通常是 Spark 没有读到 Hive Metastore 配置。

执行：

```bash
./scripts/spark/prepare_spark_hive_conf.sh
```

确认：

```bash
ls $SPARK_HOME/conf/hive-site.xml
```

### 9.2 Spark 连接 MySQL Metastore 失败

如果报 MySQL JDBC Driver 相关错误，确认 Hive 的 MySQL 驱动存在：

```bash
ls $HIVE_HOME/lib/mysql-connector*.jar
ls $HIVE_HOME/lib/mysql-connector-j*.jar
```

如果没有输出 jar 文件，说明驱动缺失。Spark 已经通过 `hive-site.xml` 知道 Metastore 使用 MySQL，但 Driver classpath 中没有 MySQL JDBC Driver，因此会报：

```text
java.sql.SQLException: No suitable driver found for jdbc:mysql://localhost:3306/hive_metastore
```

解决方式：

```bash
cd /tmp
wget https://repo1.maven.org/maven2/com/mysql/mysql-connector-j/8.4.0/mysql-connector-j-8.4.0.jar
cp mysql-connector-j-8.4.0.jar $HIVE_HOME/lib/
ls $HIVE_HOME/lib/mysql-connector-j-8.4.0.jar
```

然后重新准备和检查 Spark 配置：

```bash
./scripts/spark/prepare_spark_hive_conf.sh
./scripts/spark/check_spark_prerequisites.sh
```

`run_area_recommendation.sh` 会自动将该 Jar 通过 `--jars` 传给 Spark。

### 9.3 YARN 模式失败但 local 模式成功

可以先用本地模式确认逻辑：

```bash
SPARK_MASTER=local[*] ./scripts/spark/run_area_recommendation.sh
```

如果本地模式成功，YARN 模式失败，重点检查：

- Hadoop/YARN 是否启动。
- `JAVA_HOME` 是否为 JDK 8。
- `HADOOP_CONF_DIR` 是否正确。
- YARN Web UI 中的失败日志。

### 9.4 写入 Spark ADS 表时报 dynamic partition strict mode

如果 Spark 写表时报：

```text
Dynamic partition strict mode requires at least one static partition column.
To turn this off set hive.exec.dynamic.partition.mode=nonstrict
```

说明 Spark 写 Hive 分区表时触发了 Hive 动态分区严格模式。当前任务输出表按 `dt` 动态分区写入，因此需要显式开启非严格模式。

脚本中已设置：

```python
spark.conf.set("hive.exec.dynamic.partition", "true")
spark.conf.set("hive.exec.dynamic.partition.mode", "nonstrict")
spark.conf.set("spark.sql.sources.partitionOverwriteMode", "dynamic")
```

如果你遇到这个问题，请同步最新的：

```text
spark-jobs/area_recommendation_job.py
```

然后重新运行：

```bash
./scripts/spark/run_area_recommendation.sh
```

## 10. 本阶段实际问题记录

### 10.1 问题一：Spark 无法连接 Hive Metastore

实际报错：

```text
java.sql.SQLException: No suitable driver found for jdbc:mysql://localhost:3306/hive_metastore
AnalysisException: Unable to instantiate org.apache.hadoop.hive.ql.metadata.SessionHiveMetaStoreClient
```

问题现象：

```text
Spark 已经读取到了 hive-site.xml，并知道 Hive Metastore 使用 MySQL，
但 Spark Driver 进程中没有 MySQL JDBC Driver。
```

排查命令：

```bash
ls $HIVE_HOME/lib/mysql-connector*.jar
ls $HIVE_HOME/lib/mysql-connector-j*.jar
```

如果没有 jar 文件，说明 Hive 或 Spark 连接 MySQL Metastore 时缺少 JDBC 驱动。

解决方式：

```bash
cd /tmp
wget https://repo1.maven.org/maven2/com/mysql/mysql-connector-j/8.4.0/mysql-connector-j-8.4.0.jar
cp mysql-connector-j-8.4.0.jar $HIVE_HOME/lib/
```

然后重新执行：

```bash
./scripts/spark/prepare_spark_hive_conf.sh
./scripts/spark/check_spark_prerequisites.sh
./scripts/spark/run_area_recommendation.sh
```

项目修复：

```text
run_area_recommendation.sh
```

已增强为：

- 如果 `HIVE_HOME` 未设置，直接报错退出。
- 如果 `$HIVE_HOME/lib` 下找不到 MySQL JDBC Driver，直接报错退出。
- 自动将 JDBC Jar 添加到 `--jars`。
- 自动将 JDBC Jar 添加到 `--driver-class-path`。
- 自动设置 `spark.executor.extraClassPath`。

复盘结论：

```text
Spark 读取 Hive 表时，不仅需要 hive-site.xml，
还需要 Hive Metastore 底层数据库的 JDBC Driver 进入 Spark Driver classpath。
```

### 10.2 问题二：ls 显示 MySQL JDBC Jar 为红色

实际现象：

```text
ls $HIVE_HOME/lib/mysql-connector-j-8.4.0.jar
```

输出文件名为红色。

判断：

```text
红色不一定代表错误。
很多终端主题会将 .jar、.tar、.zip 等归档文件显示为红色。
```

正确判断方式：

```bash
ls -l $HIVE_HOME/lib/mysql-connector-j-8.4.0.jar
du -h $HIVE_HOME/lib/mysql-connector-j-8.4.0.jar
file $HIVE_HOME/lib/mysql-connector-j-8.4.0.jar
```

只要满足：

```text
文件存在
文件大小不是 0
file 识别为 Java archive 或 zip archive
check_spark_prerequisites.sh 通过
```

即可认为该问题已经解决。

复盘结论：

```text
不要根据终端颜色判断文件是否异常，应根据文件是否存在、大小和检查脚本结果判断。
```

### 10.3 问题三：Spark 写 Hive 分区表时报动态分区严格模式错误

实际报错：

```text
Dynamic partition strict mode requires at least one static partition column.
To turn this off set hive.exec.dynamic.partition.mode=nonstrict
```

问题原因：

```text
Spark 使用 partitionBy("dt").saveAsTable(...) 写 Hive 表，
dt 是动态分区字段，而 Hive 默认动态分区严格模式要求至少有一个静态分区。
```

解决方式：

在 SparkSession 创建后设置：

```python
spark.conf.set("hive.exec.dynamic.partition", "true")
spark.conf.set("hive.exec.dynamic.partition.mode", "nonstrict")
spark.conf.set("spark.sql.sources.partitionOverwriteMode", "dynamic")
```

并在写表前再次设置：

```python
df.sparkSession.sql("SET hive.exec.dynamic.partition=true")
df.sparkSession.sql("SET hive.exec.dynamic.partition.mode=nonstrict")
```

项目修复：

```text
spark-jobs/area_recommendation_job.py
```

已加入上述配置。

复盘结论：

```text
Spark 写 Hive 动态分区表时，需要显式关闭 Hive 动态分区严格模式。
这类配置应该写入 Spark 任务本身，而不是依赖用户手动设置。
```

## 11. 当前局限

当前 Spark 任务是 MVP 版本，存在以下局限：

1. 输入直接使用 Hive DWS 表，暂未从 ODS 开始完整重做清洗链路。
2. 评分模型仍是规则模型，不是机器学习模型。
3. 输出表写回 Hive，尚未直接写入 MySQL。
4. 当前只有离线批处理，没有 Spark Structured Streaming。
5. 任务未按日期参数增量处理，当前是全量覆盖输出。

这些局限符合 MVP 阶段目标：先跑通 Spark 主分析闭环。

## 12. 后续扩展方向

### 12.1 增加日期参数

后续可以增加：

```bash
--dt 2026-05-20
```

让 Spark 只处理某一天数据，便于调度和增量计算。

### 12.2 写入 MySQL

阶段 6 可以使用 Spark JDBC 将 `spark_ads_*` 表同步到 MySQL。

技术栈：

```text
PySpark DataFrameWriter + JDBC + MySQL
```

### 12.3 引入机器学习评分

后续可以基于历史订单、交通、天气、航线数据训练模型，预测低空配送适配度。

可选技术：

```text
Spark MLlib
scikit-learn
```

### 12.4 接入 Spark Structured Streaming

后续实时增强阶段可以接入：

```text
Kafka → Spark Structured Streaming → MySQL / HBase
```

用于实时订单和实时交通状态分析。

## 13. 阶段结论

阶段 5 已完成 Spark 主分析任务第一版。当前任务读取 Hive DWS 数据，使用 Spark DataFrame API 计算区域推荐、配送方式对比和航线效率排行，并写回 Hive Spark ADS 表。

下一阶段应进入：

```text
阶段 6：MySQL 结果库
```

阶段 6 将把 ADS 分析结果同步到 MySQL，为后续 Spring Boot 后端接口和 Vue 前端展示提供查询数据。
