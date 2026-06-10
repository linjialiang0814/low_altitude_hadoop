# 项目规划文档

## 1. 项目定位

本项目定位为一个基于 Hadoop 生态的智慧交通与低空物流协同分析平台。它不是单纯的前端展示项目，也不是只跑几个离线 SQL 的练习项目，而是一条完整的数据开发链路：

```text
数据模拟
→ 数据落地
→ HDFS 存储
→ Hive 数仓建模
→ MapReduce / Spark 离线计算
→ MySQL 结果服务
→ Spring Boot 接口
→ Vue + ECharts 可视化
```

项目核心目标是通过多源数据分析回答一个业务问题：

```text
在城市不同区域和时段中，哪些场景更适合使用低空物流来缓解地面交通压力并提升配送效率？
```

## 2. 建设原则

### 2.1 先跑通闭环，再扩展能力

项目应先实现一个最小可行版本，也就是 MVP。MVP 不追求功能多，而是要求完整跑通：

```text
生成数据
→ 上传 HDFS
→ Hive 建表
→ Spark / MapReduce 计算
→ 结果写入 MySQL
→ 页面展示核心指标
```

只要这条链路跑通，后续增加更多数据、指标、图表、调度和实时计算都会比较自然。

### 2.2 先离线，后实时

第一阶段不引入 Kafka、HBase、Redis、DolphinScheduler 等组件。先用离线批处理完成主要分析，等离线链路稳定后，再把实时数据流和调度系统作为增强模块。

### 2.3 先模拟数据，后接真实数据

项目初期使用 Python 生成结构化模拟数据。这样可以控制数据规模、字段质量和业务关系，避免过早被真实数据获取和清洗复杂度拖住。

### 2.4 数据分层要清晰

Hive 数仓必须体现 ODS、DWD、DWS、ADS 分层。即使数据规模不大，也要保持数据开发项目的结构感。

### 2.5 Hadoop 组件要有真实作用

HDFS、YARN、MapReduce、Spark、Hive 都要参与项目链路，而不是只出现在 README 中：

- HDFS 存储原始数据和数仓数据。
- YARN 调度 MapReduce 和 Spark 任务。
- MapReduce 至少完成一个基础统计任务。
- Spark 完成主分析任务。
- Hive 承担数仓建模和 SQL 分析。

## 3. 项目总体模块

项目可以拆成八个主要模块。

| 模块 | 目录建议 | 核心职责 |
| --- | --- | --- |
| 数据设计模块 | `docs/` | 设计业务实体、字段、指标、数据字典 |
| 数据生成模块 | `data-generator/` | 使用 Python 生成模拟数据 |
| 样例数据模块 | `data-samples/` | 保存小规模 CSV/JSON 样例数据 |
| HDFS 与脚本模块 | `scripts/` | 上传数据、创建目录、运行任务 |
| Hive 数仓模块 | `hive-sql/` | 建表、清洗、汇总、ADS 结果 SQL |
| MapReduce 模块 | `hadoop-mapreduce/` | 实现基础批处理统计任务 |
| Spark 分析模块 | `spark-jobs/` | 实现多源关联、指标计算、评分模型 |
| 应用展示模块 | `backend/`、`frontend/` | 提供接口和可视化页面 |

## 4. 推荐目录结构

```text
hadoop_project/
  README.md
  docs/
    environment-setup.md
    project-plan.md
    data-dictionary.md
    data-warehouse-design.md
    metrics-design.md
  data-generator/
    README.md
    requirements.txt
    generate_all.py
    generators/
  data-samples/
    raw/
    expected/
  scripts/
    hdfs/
    hive/
    spark/
    mysql/
  hive-sql/
    ods/
    dwd/
    dws/
    ads/
  hadoop-mapreduce/
  spark-jobs/
  backend/
  frontend/
```

## 5. 分阶段实施路线

### 阶段 0：项目基础整理

目标：把项目文档、目录、基础约定建立起来。

主要任务：

1. 固化环境版本和安装文档。
2. 建立项目目录结构。
3. 明确 MVP 范围。
4. 编写数据字典和指标设计文档。

预期产出：

- `docs/environment-setup.md`
- `docs/project-plan.md`
- `docs/data-dictionary.md`
- `docs/metrics-design.md`
- 初始项目目录结构

完成标准：

- 新成员可以通过文档理解项目做什么、怎么做、先做哪一部分。

### 阶段 1：数据模型与模拟数据

目标：先把业务数据造出来。

主要任务：

1. 设计区域、道路、订单、无人机航线、天气、管制区域等主题数据。
2. 编写 Python 数据生成程序。
3. 生成 1 天、7 天、30 天三种规模的数据。
4. 保证不同表之间存在可关联字段，例如 `area_id`、`route_id`、`order_id`。
5. 输出 CSV 文件，先不急着引入 Kafka。

核心数据表：

| 数据主题 | 文件示例 | 用途 |
| --- | --- | --- |
| 区域基础表 | `dim_area.csv` | 区域名称、经纬度、功能类型 |
| 道路交通表 | `traffic_flow.csv` | 区域车流量、速度、拥堵指数 |
| 配送订单表 | `delivery_order.csv` | 地面配送与低空配送分析基础 |
| 无人机航线表 | `uav_route.csv` | 航线距离、耗时、风险等级 |
| 天气数据表 | `weather.csv` | 风速、雨量、能见度、天气风险 |
| 空域管制表 | `airspace_control.csv` | 禁飞、限飞、临时管制 |

预期产出：

- `data-generator/` 数据生成程序
- `data-samples/raw/` 样例数据
- `docs/data-dictionary.md`

完成标准：

- 可以一键生成一批 CSV 数据。
- 每张表字段清楚，数据能互相关联。
- 数据规模可配置，例如按日期范围和区域数量生成。

### 阶段 2：HDFS 数据落地

目标：把模拟数据按照数仓规范上传到 HDFS。

主要任务：

1. 创建 HDFS 项目根目录。
2. 设计 ODS 数据路径规范。
3. 编写上传脚本。
4. 验证 HDFS 中的数据可读。

推荐 HDFS 路径：

```text
/data/low_altitude/ods/dim_area/
/data/low_altitude/ods/traffic_flow/dt=2026-05-20/
/data/low_altitude/ods/delivery_order/dt=2026-05-20/
/data/low_altitude/ods/uav_route/
/data/low_altitude/ods/weather/dt=2026-05-20/
/data/low_altitude/ods/airspace_control/dt=2026-05-20/
```

预期产出：

- `scripts/hdfs/init_hdfs_dirs.sh`
- `scripts/hdfs/upload_raw_data.sh`

完成标准：

- HDFS 中能看到所有原始数据。
- 可以通过 `hdfs dfs -cat` 查看样例内容。

### 阶段 3：Hive 数仓建设

目标：建立 ODS、DWD、DWS、ADS 四层数仓。

主要任务：

1. 创建 Hive 数据库。
2. 创建 ODS 外部表，映射 HDFS 原始数据。
3. 创建 DWD 明细表，处理字段类型、空值、异常值。
4. 创建 DWS 汇总表，按区域、日期、时段、航线聚合。
5. 创建 ADS 应用表，面向最终展示和接口查询。

推荐分层：

| 分层 | 目标 | 示例表 |
| --- | --- | --- |
| ODS | 原样接入 | `ods_traffic_flow`、`ods_delivery_order` |
| DWD | 明细清洗 | `dwd_order_detail`、`dwd_traffic_detail` |
| DWS | 聚合统计 | `dws_area_day_stats`、`dws_route_day_stats` |
| ADS | 应用结果 | `ads_area_recommendation`、`ads_delivery_compare` |

预期产出：

- `hive-sql/ods/`
- `hive-sql/dwd/`
- `hive-sql/dws/`
- `hive-sql/ads/`
- `docs/data-warehouse-design.md`

完成标准：

- Hive 能查询 ODS 数据。
- DWD、DWS、ADS 表能按顺序产出。
- 每个 ADS 表都有明确的业务用途。

### 阶段 4：MapReduce 基础统计

目标：保留 Hadoop 原生批处理能力的项目体现。

主要任务：

1. 创建 MapReduce Maven 项目。
2. 实现一个或两个基础统计任务。
3. 将任务提交到 YARN 运行。
4. 输出结果到 HDFS。

推荐任务：

```text
按区域统计订单数量
按航线统计平均飞行耗时
按区域统计拥堵记录次数
```

预期产出：

- `hadoop-mapreduce/` Maven 项目
- 可运行的 MapReduce jar
- HDFS 输出结果

完成标准：

- 任务能通过 `hadoop jar` 提交到 YARN。
- YARN Web UI 可以看到任务运行记录。
- 输出结果正确。

### 阶段 5：Spark 主分析任务

目标：用 Spark 完成项目最核心的多源数据分析。

主要任务：

1. 读取 Hive 或 HDFS 数据。
2. 关联订单、交通、航线、天气、空域管制数据。
3. 计算地面配送与低空配送效率差异。
4. 计算区域交通压力、天气安全、航线稳定性。
5. 输出区域低空物流推荐评分。

核心分析逻辑：

```text
区域推荐评分 =
  交通压力得分 * 0.35
  + 低空配送效率得分 * 0.30
  + 天气安全得分 * 0.20
  + 航线稳定性得分 * 0.15
```

预期产出：

- `spark-jobs/` Spark 项目
- 区域评分结果表
- 配送方式对比结果表
- 航线效率排行结果表

完成标准：

- Spark 任务能在本地模式或 YARN 模式运行。
- 输出结果能写入 Hive ADS 层。
- 至少形成 3 张可展示结果表。

### 阶段 6：MySQL 结果库

目标：把 ADS 层结果同步到 MySQL，供后端查询。

主要任务：

1. 设计 MySQL 结果表。
2. 编写 Hive/Spark 到 MySQL 的写入逻辑。
3. 编写初始化 SQL。
4. 验证 MySQL 中结果可查询。

推荐结果表：

| 表名 | 用途 |
| --- | --- |
| `area_recommendation` | 区域低空物流推荐评分 |
| `delivery_mode_compare` | 地面与低空配送效率对比 |
| `route_efficiency_rank` | 航线效率排行 |
| `traffic_pressure_stats` | 区域交通压力统计 |

预期产出：

- `scripts/mysql/init_result_tables.sql`
- MySQL 结果表
- ADS 到 MySQL 的同步脚本或 Spark 写入逻辑

完成标准：

- 后端可以直接从 MySQL 查询展示数据。

### 阶段 7：后端接口

目标：使用 Spring Boot 提供面向前端的 REST API。

主要任务：

1. 搭建 Spring Boot 项目。
2. 连接 MySQL。
3. 实现查询接口。
4. 返回前端需要的数据结构。

推荐接口：

| 接口 | 用途 |
| --- | --- |
| `GET /api/overview` | 平台总览指标 |
| `GET /api/areas/recommendation` | 区域推荐排名 |
| `GET /api/routes/efficiency` | 航线效率排行 |
| `GET /api/delivery/compare` | 配送方式对比 |
| `GET /api/traffic/pressure` | 交通压力统计 |

预期产出：

- `backend/` Spring Boot 项目
- 可访问的 REST API

完成标准：

- 接口能从 MySQL 返回真实分析结果。
- 后端启动后可通过浏览器或 curl 验证。

### 阶段 8：前端可视化

目标：用 Vue + ECharts 做一个项目展示页面。

主要任务：

1. 搭建 Vue 项目。
2. 设计数据大屏或分析控制台。
3. 调用后端 API。
4. 展示核心图表。

推荐页面：

```text
总览页
区域推荐分析
交通压力分析
低空航线分析
配送方式对比
```

推荐图表：

- KPI 总览卡片
- 区域推荐排名柱状图
- 交通拥堵趋势折线图
- 航线效率排行条形图
- 地面配送 vs 低空配送对比图
- 区域评分分布图

预期产出：

- `frontend/` Vue 项目
- 可访问的可视化页面

完成标准：

- 页面能展示 MySQL 中的真实计算结果。
- 项目演示时能从数据链路讲到可视化结果。

### 阶段 9：自动化与增强

目标：让项目从“能跑”变成“好演示、好维护”。

可选任务：

1. 编写一键运行脚本。
2. 增加任务调度，例如 DolphinScheduler。
3. 接入 Kafka 模拟实时订单或交通流。
4. 使用 Spark Structured Streaming 做实时分析。
5. 接入地图组件展示区域和航线。
6. 增加 HBase / Redis 做快速查询。

预期产出：

- `scripts/run_pipeline.sh`
- 实时数据增强模块
- 调度系统截图或运行说明

完成标准：

- 项目具备完整演示流程。
- 文档能说明离线链路和可选实时链路。

## 6. MVP 范围

强烈建议先做 MVP。MVP 的目标不是炫技，而是尽快形成一个从数据到页面的闭环。

### 6.1 MVP 必做内容

| 部分 | MVP 内容 |
| --- | --- |
| 数据 | 生成 5 张 CSV：区域、交通、订单、航线、天气 |
| HDFS | 上传原始 CSV 到 ODS 路径 |
| Hive | 建 ODS、DWD、DWS、ADS 表 |
| MapReduce | 实现 1 个统计任务：区域订单量统计 |
| Spark | 实现 1 个核心任务：区域推荐评分 |
| MySQL | 存储区域推荐评分和配送对比结果 |
| 后端 | 提供 3 个查询接口 |
| 前端 | 展示 3 个核心图表 |

### 6.2 MVP 不做内容

MVP 阶段暂不做：

- Kafka 实时流
- HBase / Redis
- DolphinScheduler
- 用户登录权限
- 复杂地图交互
- 机器学习预测
- 多节点 Hadoop 集群

这些内容可以作为第二轮增强。

### 6.3 MVP 验收标准

MVP 完成时，应能演示以下流程：

```text
1. 执行 Python 脚本生成模拟数据
2. 执行脚本上传数据到 HDFS
3. 执行 Hive SQL 完成分层处理
4. 执行 MapReduce 统计任务
5. 执行 Spark 评分任务
6. 查看 MySQL 结果表
7. 启动后端和前端
8. 在页面看到区域推荐、配送对比、航线排行等结果
```

## 7. 核心业务指标

项目第一版重点实现以下指标。

| 指标 | 说明 | 输出层 |
| --- | --- | --- |
| 区域平均拥堵指数 | 衡量地面交通压力 | DWS / ADS |
| 区域订单量 | 衡量配送需求 | DWS / ADS |
| 低空可配送订单数 | 衡量低空物流适用范围 | DWS / ADS |
| 地面平均配送耗时 | 地面配送效率 | ADS |
| 低空平均配送耗时 | 无人机配送效率 | ADS |
| 配送节省时间 | 地面耗时 - 低空耗时 | ADS |
| 航线成功率 | 衡量航线稳定性 | DWS / ADS |
| 天气安全得分 | 基于风速、降雨、能见度计算 | ADS |
| 区域推荐评分 | 综合判断是否适合发展低空物流 | ADS |

## 8. 关键技术决策

### 8.1 数据格式

第一阶段使用 CSV。原因是 Hive 建外部表简单、调试直观、适合教学和演示。

后续可以扩展为 Parquet，提升查询性能和存储效率。

### 8.2 计算引擎分工

MapReduce 只承担少量基础统计，用于体现 Hadoop 原生批处理能力。

Spark 作为主计算引擎，用于多表关联、评分计算和结果产出。

Hive 承担数仓建模、SQL 统计和分层组织。

### 8.3 数据库分工

Hive 保存数仓数据和历史分析结果。

MySQL 保存面向页面查询的 ADS 结果。

### 8.4 开发语言

Python 用于数据生成。

Java 用于 MapReduce 和 Spring Boot。

Spark 可以优先使用 PySpark，降低开发复杂度；如果需要更贴近 Java 生态，也可以使用 Scala 或 Java。

## 9. 推荐开发顺序

实际推进时建议按以下顺序：

```text
1. 建立项目目录结构
2. 编写数据字典
3. 编写 Python 数据生成器
4. 生成样例数据
5. 上传样例数据到 HDFS
6. 编写 Hive ODS 建表 SQL
7. 编写 Hive DWD / DWS / ADS SQL
8. 编写 MapReduce 区域订单统计
9. 编写 Spark 区域推荐评分任务
10. 写入 MySQL 结果表
11. 搭建 Spring Boot 后端
12. 搭建 Vue 前端
13. 编写一键运行脚本
14. 补充项目截图和演示文档
```

## 10. 风险与应对

| 风险 | 表现 | 应对 |
| --- | --- | --- |
| 环境复杂 | Hadoop、Hive、Spark 配置问题多 | 保持单机伪分布式，先跑官方示例 |
| 数据太散 | 多表无法关联 | 先设计统一 `area_id`、`route_id`、`dt` |
| 功能过大 | 做到一半没有闭环 | 严格先做 MVP |
| 前端耗时 | 页面打磨占用大量时间 | 先用简单图表展示真实结果 |
| MapReduce 开发慢 | Java 样板代码较多 | 只实现 1 个代表性任务 |
| Hive SQL 混乱 | 分层不清晰 | 文件按 ODS、DWD、DWS、ADS 分目录 |
| 结果不可解释 | 评分公式像黑盒 | 保留各分项得分和权重 |

## 11. 项目里程碑

| 里程碑 | 内容 | 判断标准 |
| --- | --- | --- |
| M1 | 数据模型完成 | 数据字典清晰，样例数据生成成功 |
| M2 | HDFS + Hive 完成 | ODS 到 ADS 表可查询 |
| M3 | 离线计算完成 | MapReduce 和 Spark 任务可运行 |
| M4 | MySQL 结果库完成 | ADS 结果可被 MySQL 查询 |
| M5 | 后端完成 | API 返回真实分析结果 |
| M6 | 前端完成 | 页面展示核心图表 |
| M7 | 演示闭环完成 | 一套命令能跑通主要流程 |

## 12. 下一步任务

当前最适合推进的下一步是：

```text
建立项目目录结构
→ 编写 docs/data-dictionary.md
→ 实现 data-generator 第一版
```

建议先从数据字典开始，因为它会决定后续 Hive 表、Spark 任务、MySQL 结果表和前端图表的设计。

## 13. 阶段执行记录

| 阶段 | 记录文档 |
| --- | --- |
| 阶段 1：数据模型与模拟数据 | [stage-1-execution-record.md](stage-1-execution-record.md) |
| 阶段 2：HDFS 数据落地 | [stage-2-execution-record.md](stage-2-execution-record.md) |
| 阶段 3：Hive 数仓建设 | [stage-3-execution-record.md](stage-3-execution-record.md) |
| 阶段 4：MapReduce 基础统计 | [stage-4-execution-record.md](stage-4-execution-record.md) |
| 阶段 5：Spark 主分析任务 | [stage-5-execution-record.md](stage-5-execution-record.md) |
| 阶段 6：MySQL 结果库 | [stage-6-execution-record.md](stage-6-execution-record.md) |
| 阶段 7：后端接口 | [stage-7-execution-record.md](stage-7-execution-record.md) |
| 阶段 8：前端可视化 | [stage-8-execution-record.md](stage-8-execution-record.md) |

## 14. MVP 总结

MVP 主链路完成后，阶段总结与后续规划见：

[mvp-summary-and-next-plan.md](mvp-summary-and-next-plan.md)

## 15. 增强阶段记录

| 阶段 | 记录文档 |
| --- | --- |
| 阶段 9.1：深圳市数据真实性增强 | [stage-9-1-data-realism-record.md](stage-9-1-data-realism-record.md) |
| 阶段 9.2：可控异常注入与 DWD 数据质量报告 | [stage-9-2-data-quality-record.md](stage-9-2-data-quality-record.md) |
| 阶段 9.3：空域管制数据接入 | [stage-9-3-airspace-control-record.md](stage-9-3-airspace-control-record.md) |
| 阶段 9.4：Hive 数仓质量增强 | [stage-9-4-hive-quality-record.md](stage-9-4-hive-quality-record.md) |
| 阶段 9.5：Spark 分析能力增强 | [stage-9-5-spark-analysis-record.md](stage-9-5-spark-analysis-record.md) |
| 阶段 9.6：前端地图、起降点连线与热力视图 | [stage-9-6-frontend-map-record.md](stage-9-6-frontend-map-record.md) |
| 阶段 9.7：无人机真实飞行记录 | [stage-9-7-uav-flight-record.md](stage-9-7-uav-flight-record.md) |
| 阶段 9.8：Spark 航线特征与评分增强 | [stage-9-8-spark-route-feature-scoring.md](stage-9-8-spark-route-feature-scoring.md) |
| 阶段 9.9：真实地图底图与动态航线展示 | [stage-9-9-real-map-enhancement.md](stage-9-9-real-map-enhancement.md) |
| 阶段 9.10：Hive DWD/DWS/ADS Parquet 表格式优化 | [stage-9-10-hive-parquet-optimization.md](stage-9-10-hive-parquet-optimization.md) |
| Step10：Agentic Data Pipeline Skill 化 | [step-10-agentic-data-pipeline-plan.md](step-10-agentic-data-pipeline-plan.md) |
| Step10.2：Skill 能力地图与数据流向映射 | [step-10-2-skill-capability-map.md](step-10-2-skill-capability-map.md) |
| Step10.3：Pipeline Orchestrator Skill | [step-10-3-pipeline-orchestrator-skill.md](step-10-3-pipeline-orchestrator-skill.md) |
| Step10.4：Pipeline Status / Job Monitor Skill | [step-10-4-pipeline-status-skill.md](step-10-4-pipeline-status-skill.md) |
| Step10.5：Indicator Analysis Skill | [step-10-5-indicator-analysis-skill.md](step-10-5-indicator-analysis-skill.md) |
| Step10.6：Report Generation Skill | [step-10-6-report-generation-skill.md](step-10-6-report-generation-skill.md) |
| Step10 收口总结：Agentic Data Pipeline Skill 化 | [step-10-closeout-summary.md](step-10-closeout-summary.md) |
| Step11.1：统一执行入口与工程化运行手册 | [stage-11-1-engineering-runbook.md](stage-11-1-engineering-runbook.md) |
| Step11.2：性能与资源优化 | [stage-11-2-performance-resource-optimization.md](stage-11-2-performance-resource-optimization.md) |
