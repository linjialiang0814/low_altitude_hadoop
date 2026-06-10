# Step11.2 执行记录：性能与资源优化

## 1. 阶段目标

Step11.2 的目标不是盲目追求更高配置，而是先建立性能基线，再逐步优化 Hive、Spark、HDFS 和 MySQL 的运行效率。当前项目运行在 WSL2 单机环境中，数据规模仍偏教学和演示，因此第一版优化重点放在可观测、可调参、可复现。

## 2. 本阶段第一版完成内容

| 类型 | 内容 | 产出 |
| --- | --- | --- |
| Spark 资源参数化 | Spark 主分析任务支持通过环境变量调整 driver、executor、shuffle partitions 和 adaptive execution | `scripts/spark/run_area_recommendation.sh` |
| Spark 同步任务参数化 | ADS 同步 MySQL 任务支持同样的 Spark 资源参数 | `scripts/spark/sync_ads_to_mysql.sh` |
| 性能画像入口 | 新增只读 profiling 脚本，收集系统、HDFS、Hive、MySQL、YARN 基线信息 | `scripts/pipeline/profile_resources.sh` |
| 轻量画像优化 | `profile_resources.sh` 默认不再执行 Hive 深度 `COUNT(*)`，避免 profiling 本身触发大量 MR 任务 | `PROFILE_DEEP_COUNTS=false` |
| Spark 运行耗时记录 | Spark 主分析和 MySQL 同步任务自动记录状态、耗时与资源参数 | `scripts/spark/spark_run_metrics.sh` |
| 临时产物安全清理 | 默认 dry-run，按白名单清理旧日志、Python 缓存和 HDFS 测试输出 | `scripts/pipeline/cleanup_runtime_artifacts.sh` |
| 小文件观察 | 统计 Hive warehouse 表级和分区级文件数量、平均文件大小和风险等级 | `scripts/pipeline/profile_small_files.sh` |
| Hive SQL 执行策略 | 拆分轻量验收与深度验收，默认避免全表 `COUNT(*)` | `hive-sql/99_check_results_light.sql` |
| Spark 参数实验 | 自动对比 `spark.sql.shuffle.partitions` 不同取值下的运行耗时 | `scripts/spark/run_shuffle_partition_experiment.sh` |
| MySQL 索引检查 | 输出结果表索引清单和后端核心查询 `EXPLAIN` 计划 | `scripts/mysql/check_indexes.sh` |
| 工程记录 | 明确当前优化策略和后续方向 | 本文档 |

## 3. Spark 可调参数

| 参数 | 默认值 | 说明 |
| --- | --- | --- |
| `SPARK_DRIVER_MEMORY` | `1g` | Driver 内存 |
| `SPARK_EXECUTOR_MEMORY` | `1g` | Executor 内存 |
| `SPARK_EXECUTOR_CORES` | `1` | 单个 Executor 核数 |
| `SPARK_NUM_EXECUTORS` | `1` | Executor 数量 |
| `SPARK_SQL_SHUFFLE_PARTITIONS` | 主分析 `8`，MySQL 同步 `4` | Spark SQL shuffle 分区数 |
| `SPARK_DEFAULT_PARALLELISM` | `8` | 默认并行度，主分析任务使用 |
| `SPARK_ADAPTIVE_ENABLED` | `true` | 是否开启 AQE |
| `SPARK_METRICS_LOG_DIR` | `logs/performance/spark-runs` | Spark 运行日志与耗时摘要目录 |
| `PROFILE_DEEP_COUNTS` | `false` | 性能画像是否执行 Hive 深度行数统计 |
| `WAREHOUSE_ROOT` | `/user/hive/warehouse/<DATABASE>.db` | 小文件观察的 Hive warehouse 根目录 |
| `SMALL_FILE_BYTES` | `16777216` | 小文件判断阈值，默认 16MB |
| `MIN_FILES_FOR_COMPACTION` | `50` | 达到多少文件后才建议考虑 compaction |
| `PARTITION_FILE_WARN_THRESHOLD` | `4` | 单分区文件数量预警阈值 |
| `PARTITIONS` | `4,8,16` | Spark shuffle partitions 实验取值 |
| `REPEAT` | `1` | 每个实验取值重复次数 |
| `SET_DEFAULT_PARALLELISM_TO_SHUFFLE` | `true` | 是否让 `spark.default.parallelism` 跟随 shuffle partitions |

当前 WSL 单机环境建议保持小资源参数。数据规模扩大后再逐步增加 executor 和 shuffle partitions。

## 4. WSL 中需要执行的操作

同步新增文件：

```bash
cd ~/projects/hadoop_project

cp -r /mnt/c/Users/lin/Desktop/hadoop_project/scripts .
cp -r /mnt/c/Users/lin/Desktop/hadoop_project/docs .
cp /mnt/c/Users/lin/Desktop/hadoop_project/README.md .

chmod +x scripts/pipeline/*.sh
chmod +x scripts/spark/*.sh
```

语法检查：

```bash
bash -n scripts/pipeline/profile_resources.sh
bash -n scripts/pipeline/cleanup_runtime_artifacts.sh
bash -n scripts/pipeline/profile_small_files.sh
bash -n scripts/hive/check_results_light.sh
bash -n scripts/hive/check_results_deep.sh
bash -n scripts/spark/spark_run_metrics.sh
bash -n scripts/spark/run_area_recommendation.sh
bash -n scripts/spark/run_shuffle_partition_experiment.sh
bash -n scripts/spark/sync_ads_to_mysql.sh
bash -n scripts/mysql/check_indexes.sh
```

生成性能画像：

```bash
./scripts/pipeline/profile_resources.sh
```

如果确实需要 Hive 精确行数统计，再执行深度画像：

```bash
PROFILE_DEEP_COUNTS=true ./scripts/pipeline/profile_resources.sh
```

输出位置：

```text
logs/performance/performance_profile_<RUN_ID>.md
```

Spark 任务运行后会自动产生：

```text
logs/performance/spark-runs/area_recommendation_<RUN_ID>.log
logs/performance/spark-runs/area_recommendation_<RUN_ID>_summary.tsv
logs/performance/spark-runs/sync_ads_to_mysql_<RUN_ID>.log
logs/performance/spark-runs/sync_ads_to_mysql_<RUN_ID>_summary.tsv
logs/performance/spark-runs/spark_run_history.tsv
```

其中 `.log` 保存完整 Spark 控制台输出，`_summary.tsv` 保存单次任务状态、运行耗时和资源参数，`spark_run_history.tsv` 累积保存所有运行记录，便于后续对比不同参数。日志不会记录 MySQL 密码。

### 4.1 Spark 耗时记录验收

在 WSL 中先运行一次指定日期的 Spark 主分析：

```bash
DT=2026-05-21 ./scripts/spark/run_area_recommendation.sh
```

查看最近产生的日志和摘要：

```bash
ls -lt logs/performance/spark-runs | head
tail -n 20 logs/performance/spark-runs/area_recommendation_*.log
column -ts $'\t' logs/performance/spark-runs/spark_run_history.tsv
```

验收标准：

1. Spark 任务仍能正常执行并输出结果。
2. `.log` 文件中包含任务开始、结束、状态和 `duration_seconds`。
3. `_summary.tsv` 中包含本次任务的资源参数和耗时。
4. `spark_run_history.tsv` 新增一行本次运行记录。

### 4.2 临时产物安全清理

默认仅预览：

```bash
./scripts/pipeline/cleanup_runtime_artifacts.sh
```

确认预览结果后真正执行：

```bash
DRY_RUN=false CONFIRM_CLEANUP=true ./scripts/pipeline/cleanup_runtime_artifacts.sh
```

默认清理范围：

- `logs/` 下超过 14 天的旧日志，但保留 `spark_run_history.tsv`。
- 项目目录中的 `__pycache__`、`.pyc`、`.pyo`。
- HDFS 教程测试产物：`${HDFS_ROOT}/hadoop-test.txt`、`/tmp/wordcount-output`。

默认不会清理：

- Hive warehouse、ODS/DWD/DWS/ADS 和 MySQL 结果数据。
- YARN/Hadoop staging 目录。
- MapReduce `area_order_count` 正式输出。
- Maven `target/` 和前端 `dist/` 构建产物。

可选清理 MapReduce 输出和构建产物：

```bash
DRY_RUN=false \
CONFIRM_CLEANUP=true \
CLEAN_MAPREDUCE_OUTPUT=true \
CLEAN_BUILD_OUTPUTS=true \
./scripts/pipeline/cleanup_runtime_artifacts.sh
```

保留最近 30 天日志：

```bash
KEEP_DAYS=30 ./scripts/pipeline/cleanup_runtime_artifacts.sh
```

清理参数：

| 参数 | 默认值 | 说明 |
| --- | --- | --- |
| `DRY_RUN` | `true` | 只预览，不删除 |
| `CONFIRM_CLEANUP` | `false` | 真正执行时必须设置为 `true` |
| `KEEP_DAYS` | `14` | 保留最近多少天的日志 |
| `CLEAN_OLD_LOGS` | `true` | 清理超过保留天数的旧项目日志 |
| `CLEAN_PYTHON_CACHE` | `true` | 清理项目内 Python 缓存 |
| `CLEAN_HDFS_TEST_OUTPUTS` | `true` | 清理明确列入白名单的 HDFS 教程测试输出 |
| `CLEAN_MAPREDUCE_OUTPUT` | `false` | 是否清理 MapReduce `area_order_count` 输出 |
| `CLEAN_BUILD_OUTPUTS` | `false` | 是否清理 Maven `target/` 和前端 `dist/` |

### 4.3 小文件观察

运行表级和分区级小文件画像：

```bash
./scripts/pipeline/profile_small_files.sh
```

输出位置：

```text
logs/performance/small_files_<RUN_ID>.md
logs/performance/small_files_<RUN_ID>_summary.tsv
logs/performance/small_files_<RUN_ID>_partitions.tsv
```

如果要临时调整小文件阈值：

```bash
SMALL_FILE_BYTES=$((32 * 1024 * 1024)) \
MIN_FILES_FOR_COMPACTION=100 \
./scripts/pipeline/profile_small_files.sh
```

判断规则：

| 风险等级 | 含义 | 建议 |
| --- | --- | --- |
| `low` | 平均文件大小正常或无文件 | 无需处理 |
| `observe` | 平均文件小，但总文件数低 | 当前演示规模不建议 compaction |
| `medium` | 某个分区文件数超过阈值 | 继续观察分区写入方式 |
| `high` | 表文件数达到阈值且平均文件小 | 可以考虑 compaction |

### 4.4 小文件观察结论

参考 `small_files_20260609_112512.md`，当前结论如下：

| 观察项 | 结果 | 判断 |
| --- | --- | --- |
| 表级风险 | 所有表均为 `observe` | 文件偏小，但文件数量很少 |
| 表级文件数 | 最高约 8 个文件 | 远低于 `MIN_FILES_FOR_COMPACTION=50` |
| 分区文件数 | 每个分区基本都是 1 个文件 | 分区写入形态健康 |
| 平均文件大小 | 多数为 KB 级 | 由演示数据规模小导致，不是写入失控 |
| compaction 必要性 | 暂无 | 当前不建议实现或执行 compaction |

因此，本阶段只保留小文件观察脚本，不新增 compaction 作业。后续只有当表级文件数明显增长、单分区出现多个小文件，或 Spark/Hive 任务出现明显文件打开开销时，再考虑 compaction。

### 4.5 Hive SQL 执行策略

Hive 验收拆成两类：

| 类型 | 脚本 | 适用场景 | 是否包含全表 `COUNT(*)` |
| --- | --- | --- | --- |
| 轻量验收 | `scripts/hive/check_results_light.sh` | 日常检查、统一链路默认收尾 | 否 |
| 深度验收 | `scripts/hive/check_results_deep.sh` | 阶段验收、怀疑数据量异常、需要精确行数 | 是 |

完整 Hive 链路默认使用轻量验收：

```bash
CHECK_MODE=light ./scripts/hive/run_all_hive.sh
```

如需深度验收：

```bash
CHECK_MODE=deep ./scripts/hive/run_all_hive.sh
```

或者在已有数据基础上单独执行：

```bash
./scripts/hive/check_results_deep.sh
```

轻量验收主要检查：

1. Hive 表是否存在。
2. 关键分区是否可见。
3. 关键表是否保持 Parquet 格式。
4. DWS/ADS 是否能返回少量样例结果。
5. 数据质量摘要是否可查询。

深度验收才执行全表行数统计和更完整的质量异常明细。

### 4.6 Spark 参数实验

对比 `spark.sql.shuffle.partitions=4/8/16`：

```bash
DT=2026-05-21 \
PARTITIONS=4,8,16 \
REPEAT=1 \
./scripts/spark/run_shuffle_partition_experiment.sh
```

输出位置：

```text
logs/performance/spark-experiments/<EXPERIMENT_ID>_results.tsv
logs/performance/spark-experiments/<EXPERIMENT_ID>.md
```

建议先使用单日分区，例如 `DT=2026-05-21`，减少实验耗时和外部波动。若要提高可信度，可以把 `REPEAT` 调为 `2` 或 `3`：

```bash
DT=2026-05-21 REPEAT=3 ./scripts/spark/run_shuffle_partition_experiment.sh
```

判断方式：

1. 优先看 `status=SUCCESS` 的记录。
2. 比较 `avg_duration_seconds`，忽略 WSL 环境下几秒以内的小波动。
3. 当前演示数据很小，如果 4 和 8 接近，继续保留默认值 `8` 即可。
4. 如果 16 明显更慢，说明小数据集下过多 shuffle 分区会增加任务调度开销。

### 4.7 Spark 参数实验结论

参考 `shuffle_partitions_20260609_164008.md`，实验结果如下：

| shuffle_partitions | duration_seconds | 状态 |
| --- | --- | --- |
| 4 | 53 | SUCCESS |
| 8 | 50 | SUCCESS |
| 16 | 50 | SUCCESS |

三组任务均成功，`8` 与 `16` 均为 50 秒，`4` 为 53 秒。当前差异只有 3 秒，属于 WSL2 + YARN client + 小数据集环境下的正常波动，不足以支持修改默认参数。

当前结论：

1. 继续保留 `SPARK_SQL_SHUFFLE_PARTITIONS=8` 作为主分析默认值。
2. 不建议为了 3 秒以内的单次实验差异调整默认值。
3. `16` 没有明显收益，也没有必要上调默认值。
4. 如未来数据规模扩大，再使用 `REPEAT=3` 或更大数据量重新测试。

### 4.8 MySQL 索引检查

执行只读索引检查：

```bash
./scripts/mysql/check_indexes.sh
```

输出位置：

```text
logs/performance/mysql_index_check_<RUN_ID>.md
```

检查内容：

1. 结果表当前索引清单。
2. 后端核心查询的 `EXPLAIN` 计划。
3. 是否存在值得后续补充的可选索引。

当前建表 SQL 已经包含主要索引：

| 表 | 已有关键索引 | 覆盖场景 |
| --- | --- | --- |
| `area_recommendation` | `(dt, area_recommend_score)`、`area_id` | 区域推荐、地图按日期关联 |
| `area_overall_recommendation` | `overall_recommend_score`、`area_id` | 总体推荐、地图总体模式 |
| `area_time_slot_recommendation` | `(dt, time_slot, time_slot_recommend_score)`、`area_id`、`time_slot` | 时段推荐 |
| `route_efficiency_rank` | `(dt, route_recommend_score)`、`route_id` | 航线推荐、地图航线关联 |
| `delivery_mode_compare` | `dt`、`area_id` | 配送方式对比 |
| `map_area_node` | `area_id` 唯一索引、`area_type` | 地图区域节点 |
| `map_route_edge` | `route_id` 唯一索引、`start_area_id`、`end_area_id` | 地图航线边 |

当前数据量仍为百行级到千行级，索引策略应保持克制。只有当 `EXPLAIN` 在更大数据量下出现明显全表扫描或 filesort 成为瓶颈时，再考虑新增可选索引。

## 5. 示例运行方式

保守配置，适合当前 WSL 单机：

```bash
SPARK_DRIVER_MEMORY=1g \
SPARK_EXECUTOR_MEMORY=1g \
SPARK_EXECUTOR_CORES=1 \
SPARK_NUM_EXECUTORS=1 \
SPARK_SQL_SHUFFLE_PARTITIONS=8 \
./scripts/spark/run_area_recommendation.sh
```

只跑某一天：

```bash
DT=2026-05-21 SPARK_SQL_SHUFFLE_PARTITIONS=4 ./scripts/spark/run_area_recommendation.sh
```

如果后续数据量明显扩大，可以尝试：

```bash
SPARK_DRIVER_MEMORY=2g \
SPARK_EXECUTOR_MEMORY=2g \
SPARK_EXECUTOR_CORES=2 \
SPARK_NUM_EXECUTORS=2 \
SPARK_SQL_SHUFFLE_PARTITIONS=16 \
./scripts/spark/run_area_recommendation.sh
```

## 6. 当前优化判断

当前项目已经完成 Parquet 表格式升级，因此 11.2 不需要优先再做格式层面的重构。更值得先做的是：

1. 记录 HDFS/Hive/MySQL 当前数据规模。
2. 控制 Spark shuffle 分区，避免小数据集产生过多小任务。
3. 保持 WSL 单机资源使用温和，避免挤占 Windows 系统资源。
4. 后续根据 profiling 结果决定是否需要 compaction、分区裁剪、SQL 重写或 MySQL 索引优化。

## 7. 本次性能画像结论

参考 `performance_profile_20260604_153356.md`，当前结论如下：

| 观察项 | 结果 | 判断 |
| --- | --- | --- |
| WSL 内存 | 总内存 7.7Gi，可用约 4.3Gi | 当前 Spark 参数应保持保守，不建议盲目加 executor |
| WSL 根分区 | `/` 已用约 8.9G，空间充足 | 项目运行产物不是当前主要磁盘压力 |
| Windows C 盘 | `/mnt/c` 已用 83% | 后续应注意 Windows 侧备份、复制和大文件堆积 |
| 项目目录 | 约 113M | 本地项目体积正常 |
| 项目日志 | 约 12K | 日志暂时不是问题 |
| HDFS 项目根 | 约 922K，44 个目录、35 个文件 | 数据规模很小，小文件问题目前不严重 |
| Hive 数据量 | DWD 订单 7000 行，DWS/ADS 为百行级 | 当前瓶颈不是数据量，而是作业启动和扫描开销 |
| Hive profiling | `COUNT(*)` 触发 19 个 MR job，总耗时约 8 分钟 | profiling 脚本应默认轻量化，深度统计按需执行 |
| Parquet 格式 | DWD/DWS/Spark ADS 已是 Parquet | 表格式升级有效，无需重复投入 |
| MySQL 结果表 | ADS 行数百行级 | MySQL 暂无性能压力 |
| YARN | 当前无运行中应用 | 资源没有被长期占用 |

最关键判断：当前阶段的优化重点不是扩容，也不是复杂调参，而是减少不必要的全表扫描、控制小任务数量、保留清理和画像能力。

## 8. Step11.2 下一步计划

| 优先级 | 子方向 | 要做什么 | 原因 |
| --- | --- | --- | --- |
| P0 | profiling 轻量化 | 默认跳过 Hive 深度 `COUNT(*)`，改用元数据、分区和 HDFS size 观察 | 避免检查脚本本身消耗数分钟 |
| P1 | Spark 运行耗时记录 | 已完成：主分析与 MySQL 同步任务自动记录 start/end/duration 和资源参数 | 有了耗时，资源参数对比才有依据 |
| P1 | HDFS 与日志清理 | 已完成：按白名单和保留天数安全清理临时产物，默认 dry-run | 控制 WSL 和 HDFS 运行产物积累 |
| P2 | 小文件观察 | 已完成：统计表级和分区级文件数量、平均文件大小、风险等级 | 为未来 compaction 提供判断依据 |
| P2 | Hive SQL 执行策略 | 已完成：新增轻量验收 SQL 和深度验收脚本，`run_all_hive.sh` 默认轻量验收 | 避免每次验收都触发 MR 大量任务 |
| P3 | MySQL 索引检查 | 已完成：新增只读索引检查和核心查询 `EXPLAIN` 报告 | 当前数据量小，优先级低 |
| P3 | Spark 参数实验 | 已完成：新增自动实验脚本，对 `shuffle_partitions=4/8/16` 做小规模对比 | 只有在有耗时记录后才值得做 |

本轮已经完成 P1“Spark 运行耗时记录”、P1“HDFS 与日志清理”、P2“小文件观察”、P2“Hive SQL 执行策略”、P3“Spark 参数实验”和 P3“MySQL 索引检查”。基于当前报告，暂不推进 compaction，Spark 默认 `shuffle_partitions` 继续保留 `8`，MySQL 暂不新增强制索引。

## 9. 对“性能与资源优化”范围的定义

本阶段可以分成三类工作：

1. 资源与空间治理：HDFS 空间、日志、临时目录、旧输出、WSL 磁盘占用。
2. 计算效率优化：Hive SQL 扫描次数、Spark shuffle 分区、YARN/Spark 参数、Parquet 读取效果。
3. 可观测性建设：profile 报告、运行耗时、行数规模、文件数量、分区数量、作业数量。

当前最适合优先推进第 3 类和第 1 类，再做第 2 类。原因是项目数据规模还小，过早做复杂调参收益有限；先把观测和清理工具补齐，后续数据量上来时优化会更有方向。

## 10. 后续扩展方向

1. 将 profile、小文件观察、Spark 实验和 MySQL 索引检查结果纳入 Step10 report-generation skill。
2. 若未来接入调度器，可把 profile 作为每日或每次重跑后的质量门禁。
3. 当数据规模明显扩大后，再重新评估 compaction、Spark 参数和 MySQL 可选索引。

## 11. 阶段收口结论

Step11.2 已完成当前阶段应做的性能与资源优化闭环：

| 方向 | 状态 | 收口结论 |
| --- | --- | --- |
| 资源画像 | 已完成 | 可以稳定生成 WSL、HDFS、Hive、MySQL、YARN 基线报告 |
| profiling 轻量化 | 已完成 | 默认不再触发 Hive 深度 `COUNT(*)`，避免检查脚本自身造成大量 MR job |
| Spark 耗时记录 | 已完成 | Spark 主分析和 ADS 同步均可沉淀运行日志、耗时和资源参数 |
| 临时产物清理 | 已完成 | 已提供 dry-run 优先的安全清理脚本，默认不触碰数仓和结果库 |
| 小文件观察 | 已完成 | 当前文件数很低，不需要 compaction |
| Hive SQL 执行策略 | 已完成 | 已拆分轻量验收和深度验收，默认日常链路使用轻量验收 |
| Spark 参数实验 | 已完成 | `4/8/16` 差异很小，默认继续保留 `8` |
| MySQL 索引检查 | 已完成 | 已提供只读索引和 `EXPLAIN` 检查入口，当前不强制新增索引 |

当前不做的事项：

1. 不做 compaction：当前每个分区基本 1 个文件，表级文件数最高约 8。
2. 不调整 Spark 默认 shuffle partitions：实验差异只有 3 秒，默认 `8` 更稳。
3. 不盲目增加 Spark executor 或内存：WSL 单机和当前数据规模下收益不明确。
4. 不立即新增 MySQL 索引：现有索引已覆盖主要查询，当前数据规模下额外索引收益有限。

Step11.2 可以正式收口。后续若继续工程化增强，优先考虑报告集成或调度化，而不是继续在当前小数据规模下做重型性能优化。
