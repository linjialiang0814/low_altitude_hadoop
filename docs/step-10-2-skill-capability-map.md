# Step10.2：Skill 能力地图与数据流向映射

## 1. 目标

Step10.2 的目标是把当前 5 个核心 Skill 放入完整的数据开发链路中，明确它们与数仓分层、数据流向、技术组件和后续智能体能力之间的关系。

这一阶段不新增复杂执行逻辑，重点是形成清晰的能力地图：

- 哪个 Skill 负责哪个数据处理环节。
- 输入数据来自哪里。
- 输出数据落到哪一层。
- 依赖哪些技术组件。
- 后续可以扩展成哪些智能体能力。

## 2. 总体能力地图

```mermaid
flowchart LR
    A["Data Source<br/>模拟交通、订单、天气、空域、飞行记录"] --> B["data-generation-skill<br/>生成深圳低空物流 CSV"]
    B --> C["data-ingestion-skill<br/>上传 HDFS ODS"]
    C --> D["hive-warehouse-skill<br/>ODS/DWD/DWS/ADS 建表与装载"]
    D --> E["dwd-quality-skill<br/>DWD 质量检查与治理报告"]
    D --> F["spark-analysis-skill<br/>Spark ADS 推荐与评分"]
    F --> G["MySQL / Backend / Frontend<br/>结果服务与地图展示"]
    E --> H["Agent Layer<br/>诊断、解释、报告、编排"]
    F --> H
```

## 3. 数仓分层映射

| 数仓层级 | 数据状态 | 当前对应 Skill | 主要产出 |
| --- | --- | --- | --- |
| Data Source | 模拟生成的业务源数据 | `data-generation-skill` | `data-samples/raw/*.csv` |
| ODS | HDFS 原始层，保留 CSV 结构 | `data-ingestion-skill` | `/data/low_altitude/ods/*` |
| DWD | Hive 明细清洗层 | `hive-warehouse-skill`、`dwd-quality-skill` | `dwd_*` 表、质量报告表 |
| DWS | Hive 主题汇总层 | `hive-warehouse-skill` | `dws_area_day_stats`、`dws_route_day_stats` 等 |
| ADS | Hive/Spark 应用指标层 | `hive-warehouse-skill`、`spark-analysis-skill` | `ads_*`、`spark_ads_*` 表 |
| Service | 结果服务层 | `mysql-sync-skill`，后续可扩展 `api-check-skill` | MySQL 结果表、后端 API |
| Agent | 智能体解释与编排层 | 后续可扩展分析、报告、监控类 Skill | 问数、诊断、调度建议、报告 |

## 4. 数据流向映射

```mermaid
flowchart TD
    S1["Step A<br/>生成原始 CSV"] --> S2["Step B<br/>上传 HDFS ODS"]
    S2 --> S3["Step C<br/>Hive 创建 ODS 外表"]
    S3 --> S4["Step D<br/>DWD 清洗过滤与质量记录"]
    S4 --> S5["Step E<br/>DWS 区域、航线、时段、空域汇总"]
    S5 --> S6["Step F<br/>Hive ADS 指标计算"]
    S5 --> S7["Step G<br/>Spark ADS 推荐评分"]
    S6 --> S8["Step H<br/>MySQL 同步与接口服务"]
    S7 --> S8
    S8 --> S9["Step I<br/>前端地图、热力、航线展示"]
```

## 5. 当前 5 个 Skill 的职责边界

| Skill | 输入 | 执行动作 | 输出 | 成功标志 |
| --- | --- | --- | --- | --- |
| `data-generation-skill` | 日期、天数、订单量、异常比例等参数 | 生成并校验 CSV | 本地 `data-samples/raw` | 所需 CSV 存在且校验通过 |
| `data-ingestion-skill` | 本地 raw CSV、HDFS 根路径 | 初始化 HDFS 目录并上传 ODS | HDFS ODS 路径 | `hdfs dfs -ls -R` 能看到各表数据 |
| `hive-warehouse-skill` | HDFS ODS 数据、Hive SQL | 创建并装载 ODS/DWD/DWS/ADS | Hive 数仓表 | `99_check_results.sql` 有正常行数 |
| `dwd-quality-skill` | Hive DWD/ODS/DWS 表 | 执行质量检查 SQL | 质量报告、检查输出 | 高风险异常符合预期或为 0 |
| `spark-analysis-skill` | Hive DWS 表 | 运行 Spark 推荐评分任务 | `spark_ads_*` 表 | Spark 结果表有数据且可查询 |

## 6. 技术组件映射

| 技术组件 | 在 Skill 体系中的角色 | 相关 Skill |
| --- | --- | --- |
| Python | 数据生成、校验、Spark PySpark 任务 | `data-generation-skill`、`spark-analysis-skill` |
| Faker | 提升模拟数据真实性 | `data-generation-skill` |
| HDFS | 原始数据落地与数仓底层存储 | `data-ingestion-skill`、`hive-warehouse-skill` |
| YARN | MapReduce 和 Spark 资源调度 | `hive-warehouse-skill`、`spark-analysis-skill` |
| Hive | 数仓建模、清洗、汇总、ADS 计算 | `hive-warehouse-skill`、`dwd-quality-skill` |
| Parquet | DWD/DWS/ADS 主链路表格式优化 | `hive-warehouse-skill`、`spark-analysis-skill` |
| Spark SQL / PySpark | 多源关联、推荐评分、特征计算 | `spark-analysis-skill` |
| MySQL | ADS 结果服务化 | `mysql-sync-skill` |
| Spring Boot / Vue | API 与可视化 | 后续 `api-check-skill`、`frontend-check-skill` |

## 7. Skill 扩展地图

当前 5 个 Skill 属于“执行型 Skill”。后续可以按能力补齐：

| Skill | 类型 | 状态 | 作用 |
| --- | --- | --- | --- |
| `pipeline-orchestrator-skill` | 编排型 | 已实现 | 按目标串联生成、上传、Hive、质量、Spark、同步 |
| `pipeline-status-skill` | 监控型 | 已实现 | 检查 HDFS、Hive、Spark、MySQL、API 是否正常 |
| `mysql-sync-skill` | 执行型 | 已实现 | 将 Spark ADS 同步到 MySQL |
| `indicator-analysis-skill` | 分析型 | 已实现 | 解释区域、时段、航线评分变化原因 |
| `agent-query-skill` | 问数型 | 待实现 | 将自然语言问题转为 SQL 或 API 查询 |
| `report-generation-skill` | 输出型 | 已实现 | 生成运行报告、质量报告、专题分析报告 |
| `failure-diagnosis-skill` | 诊断型 | 待实现 | 根据日志识别 Hadoop/Hive/Spark 常见失败原因 |

## 8. 推荐调用链路

### 8.1 全量重跑链路

```text
data-generation-skill
-> data-ingestion-skill
-> hive-warehouse-skill
-> dwd-quality-skill
-> spark-analysis-skill
-> mysql-sync-skill
-> pipeline-status-skill
```

### 8.2 指定日期重算链路

```text
data-generation-skill（按日期生成或已有数据）
-> data-ingestion-skill
-> hive-warehouse-skill
-> dwd-quality-skill
-> spark-analysis-skill（DT=yyyy-MM-dd）
```

### 8.3 异常数据验证链路

```text
data-generation-skill（ANOMALY_RATE=0.02）
-> data-ingestion-skill
-> hive-warehouse-skill
-> dwd-quality-skill
-> indicator-analysis-skill
```

## 9. 10.2 验收标准

10.2 完成后应满足：

- 已形成 Step10 总体能力地图。
- 已明确 5 个核心 Skill 与数仓分层的映射关系。
- 已明确 5 个核心 Skill 的输入、动作、输出、成功标志。
- 已明确后续 Skill 扩展方向。
- 后续扩展新的编排、监控和分析类 Skill 时，可以直接根据本映射确定调用顺序。
