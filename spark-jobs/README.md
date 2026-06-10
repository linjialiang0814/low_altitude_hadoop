# Spark 分析模块

本目录用于存放 Spark 数据分析任务。

MVP 阶段已实现：

- 区域低空物流推荐评分
- 地面配送与低空配送效率对比
- 航线效率排行
- 基于实际飞行记录的动态航线稳定性评分
- 基于成功率、风险、效率、活跃度和置信度的航线综合推荐评分

当前使用 PySpark 实现，读取 Hive DWS 表，输出 Spark ADS 表：

- `spark_ads_area_recommendation`
- `spark_ads_delivery_mode_compare`
- `spark_ads_route_efficiency_rank`
- `spark_ads_area_time_slot_recommendation`
- `spark_ads_area_overall_recommendation`

## 运行

确保 Hive 阶段已经跑通，并且 Spark 能读取 Hive Metastore。

在 WSL 项目根目录执行：

```bash
./scripts/spark/run_area_recommendation.sh
```

手动执行：

```bash
spark-submit \
  --master yarn \
  --deploy-mode client \
  spark-jobs/area_recommendation_job.py \
  --database low_altitude_logistics
```

如果 Spark 无法连接 Hive Metastore，通常需要将 Hive 配置复制到 Spark：

```bash
cp $HIVE_HOME/conf/hive-site.xml $SPARK_HOME/conf/
```

如果 Hive Metastore 使用 MySQL，还可能需要在提交任务时添加 MySQL JDBC 驱动，项目脚本会自动尝试查找 `$HIVE_HOME/lib/mysql-connector*.jar` 并通过 `--jars` 传入。

## 同步 ADS 到 MySQL

阶段 6 使用：

```bash
./scripts/spark/sync_ads_to_mysql.sh
```

该脚本读取：

- `spark_ads_area_recommendation`
- `spark_ads_delivery_mode_compare`
- `spark_ads_route_efficiency_rank`
- `spark_ads_area_time_slot_recommendation`
- `spark_ads_area_overall_recommendation`

写入 MySQL：

- `area_recommendation`
- `delivery_mode_compare`
- `route_efficiency_rank`
- `area_time_slot_recommendation`
- `area_overall_recommendation`

航线效率排行优先使用 Hive `dws_route_day_stats` 中由 `uav_flight_record` 聚合得到的真实成功率和实际平均耗时。没有飞行记录的航线使用静态航线档案作为回退值，可通过 `metric_source` 字段区分。

阶段 9.8 起，Spark 额外输出 `route_recommend_score` 和各分项特征得分，区域推荐中的航线特征也使用增强后的航线综合推荐评分。
