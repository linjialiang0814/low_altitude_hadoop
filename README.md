# 基于 Hadoop 的智慧交通与低空物流协同分析平台

## 项目简介

本项目面向智慧交通与低空经济融合场景，构建一个基于 Hadoop 生态的大数据分析平台。系统围绕城市地面交通、低空无人机物流、配送订单、气象环境、区域管制等多源数据，完成数据采集、存储、清洗、计算、分析和可视化展示，为城市低空物流调度、交通压力评估和地空协同决策提供数据支撑。

项目重点不只是展示页面，而是完整体现大数据开发链路：使用 HDFS 存储原始数据，使用 YARN 管理计算资源，结合 MapReduce 和 Spark 完成离线统计与综合评分，使用 Hive 构建分层数据仓库，最终将分析结果写入 MySQL，并通过后端接口和前端可视化页面展示分析结果。

## 项目文档

- [项目规划文档](docs/project-plan.md)
- [WSL2 Ubuntu 环境搭建指南](docs/environment-setup.md)
- [数据字典](docs/data-dictionary.md)
- [指标设计文档](docs/metrics-design.md)
- [阶段 1 执行记录：数据模型与模拟数据](docs/stage-1-execution-record.md)
- [阶段 2 执行记录：HDFS 数据落地](docs/stage-2-execution-record.md)
- [阶段 3 执行记录：Hive 数仓建设](docs/stage-3-execution-record.md)
- [阶段 4 执行记录：MapReduce 基础统计](docs/stage-4-execution-record.md)
- [阶段 5 执行记录：Spark 主分析任务](docs/stage-5-execution-record.md)
- [阶段 6 执行记录：MySQL 结果库](docs/stage-6-execution-record.md)
- [阶段 7 执行记录：后端接口](docs/stage-7-execution-record.md)
- [阶段 8 执行记录：前端可视化](docs/stage-8-execution-record.md)
- [MVP 阶段总结与后续规划](docs/mvp-summary-and-next-plan.md)
- [阶段 9.1 执行记录：深圳市数据真实性增强](docs/stage-9-1-data-realism-record.md)
- [阶段 9.2 执行记录：可控异常注入与 DWD 数据质量报告](docs/stage-9-2-data-quality-record.md)
- [阶段 9.3 执行记录：空域管制数据接入](docs/stage-9-3-airspace-control-record.md)
- [阶段 9.4 执行记录：Hive 数仓质量增强](docs/stage-9-4-hive-quality-record.md)
- [阶段 9.5 执行记录：Spark 分析能力增强](docs/stage-9-5-spark-analysis-record.md)
- [阶段 9.6 执行记录：前端地图、起降点连线与热力视图](docs/stage-9-6-frontend-map-record.md)
- [阶段 9.7 执行记录：无人机真实飞行记录](docs/stage-9-7-uav-flight-record.md)
- [阶段 9.8 执行记录：Spark 航线特征与评分增强](docs/stage-9-8-spark-route-feature-scoring.md)
- [阶段 9.9 执行记录：真实地图底图与动态航线展示](docs/stage-9-9-real-map-enhancement.md)
- [阶段 9.10 执行记录：Hive DWD/DWS/ADS Parquet 表格式优化](docs/stage-9-10-hive-parquet-optimization.md)
- [Step10 计划：Agentic Data Pipeline Skill 化](docs/step-10-agentic-data-pipeline-plan.md)
- [Step10.2：Skill 能力地图与数据流向映射](docs/step-10-2-skill-capability-map.md)
- [Step10.3 执行记录：Pipeline Orchestrator Skill](docs/step-10-3-pipeline-orchestrator-skill.md)
- [Step10.4 执行记录：Pipeline Status / Job Monitor Skill](docs/step-10-4-pipeline-status-skill.md)
- [Step10.5 执行记录：Indicator Analysis Skill](docs/step-10-5-indicator-analysis-skill.md)
- [Step10.6 执行记录：Report Generation Skill](docs/step-10-6-report-generation-skill.md)
- [Step10 收口总结：Agentic Data Pipeline Skill 化](docs/step-10-closeout-summary.md)
- [Step11.1 执行记录：统一执行入口与工程化运行手册](docs/stage-11-1-engineering-runbook.md)
- [Step11.2 执行记录：性能与资源优化](docs/stage-11-2-performance-resource-optimization.md)

## 项目背景

随着智慧城市建设和低空经济发展，无人机配送、低空巡检、城市应急运输等新型业务逐渐进入实际应用阶段。传统地面交通系统容易受到拥堵、事故、天气和道路条件影响，而低空物流在部分场景中具备路径更短、时效更高、调度更灵活的优势。

但是，低空物流并不能脱离城市交通体系独立运行。无人机起降点布局、配送订单分布、地面道路拥堵情况、天气变化、禁飞区限制等因素都会影响低空物流的运行效率和安全性。因此，需要通过多源数据融合分析，判断哪些区域、哪些时段、哪些订单更适合采用低空配送方式。

## 建设目标

本项目的核心目标是构建一个城市地面交通与低空物流协同分析平台，实现以下能力：

1. 采集和模拟城市交通流、配送订单、无人机航线、气象、区域管制等多源数据。
2. 将原始数据统一存储到 HDFS，形成可追溯的数据湖基础。
3. 使用 Hive 构建 ODS、DWD、DWS、ADS 分层数据仓库。
4. 使用 MapReduce 完成典型离线统计任务，体现 Hadoop 原生批处理能力。
5. 使用 Spark 完成多源数据关联、指标聚合和区域综合评分计算。
6. 将核心分析结果写入 MySQL，供业务系统和可视化大屏查询。
7. 通过前端页面展示交通拥堵、低空航线效率、配送方式对比、区域推荐等结果。

## 典型业务问题

平台主要回答以下问题：

- 哪些城市区域地面交通拥堵严重，适合引入低空物流？
- 哪些订单使用无人机配送相比地面配送能明显节省时间？
- 哪些低空航线在历史运行中效率更高、风险更低？
- 不同天气条件下，无人机配送的可用性如何变化？
- 哪些区域适合建设无人机起降点或低空物流节点？
- 哪些时段适合优先调度低空配送资源？

## 总体架构

```text
数据源层
  ├─ 地面交通数据
  ├─ 配送订单数据
  ├─ 无人机航线数据
  ├─ 气象数据
  └─ 禁飞区 / 限飞区数据

数据采集层
  ├─ Python 数据模拟程序
  ├─ Flume 日志采集
  └─ Kafka 实时数据通道，可选

数据存储层
  ├─ HDFS 原始数据存储
  └─ Hive 数据仓库

资源调度层
  └─ YARN

计算分析层
  ├─ MapReduce 基础统计任务
  └─ Spark 清洗、关联、聚合、评分计算

结果服务层
  ├─ MySQL 分析结果库
  ├─ HBase / Redis，可选
  └─ Spring Boot 后端接口

可视化层
  ├─ Vue 前端应用
  ├─ ECharts 图表
  └─ 地图可视化组件
```

## 技术栈

### 大数据组件

| 技术 | 作用 |
| --- | --- |
| HDFS | 存储交通、订单、航线、天气等原始数据和中间结果 |
| YARN | 为 MapReduce 和 Spark 任务提供资源调度 |
| MapReduce | 完成基础批处理统计，例如区域订单量、航线平均耗时 |
| Spark | 完成数据清洗、多表关联、综合评分和复杂分析 |
| Hive | 构建分层数据仓库，支持 SQL 分析 |
| Flume | 采集模拟日志并写入 HDFS，可选 |
| Kafka | 支持实时数据流接入，可作为扩展模块 |
| HBase | 存储高频查询的区域状态或航线状态，可选 |

### 应用开发组件

| 技术 | 作用 |
| --- | --- |
| Python | 模拟生成交通、订单、无人机、天气等数据 |
| Java / Scala | 编写 MapReduce、Spark 或后端服务 |
| Spring Boot | 提供后端接口服务 |
| MySQL | 存储 ADS 层结果和业务查询数据 |
| Vue | 构建前端页面 |
| ECharts | 展示统计图表和趋势分析 |
| 地图 API | 展示区域热力、航线轨迹和起降点分布 |

## 数据主题设计

项目初期可以围绕以下数据主题建设：

### 地面交通数据

示例字段：

- `record_id`：记录 ID
- `area_id`：区域 ID
- `road_id`：道路 ID
- `record_time`：采集时间
- `vehicle_count`：车辆数量
- `avg_speed`：平均速度
- `congestion_index`：拥堵指数
- `event_type`：交通事件类型

### 配送订单数据

示例字段：

- `order_id`：订单 ID
- `start_area_id`：起点区域
- `end_area_id`：终点区域
- `order_time`：下单时间
- `goods_type`：货物类型
- `weight`：货物重量
- `ground_distance`：地面配送距离
- `ground_estimated_time`：地面预计耗时
- `uav_available`：是否适合无人机配送

### 无人机航线数据

示例字段：

- `route_id`：航线 ID
- `start_point`：起飞点
- `end_point`：降落点
- `flight_distance`：飞行距离
- `avg_flight_time`：平均飞行耗时
- `success_rate`：飞行成功率
- `risk_level`：风险等级
- `status`：航线状态

### 气象数据

示例字段：

- `weather_id`：气象记录 ID
- `area_id`：区域 ID
- `record_time`：采集时间
- `temperature`：温度
- `wind_speed`：风速
- `visibility`：能见度
- `rainfall`：降雨量
- `weather_level`：天气风险等级

### 区域管制数据

示例字段：

- `control_id`：管制记录 ID
- `area_id`：区域 ID
- `control_type`：管制类型
- `start_time`：开始时间
- `end_time`：结束时间
- `description`：说明

## 数据仓库分层

建议采用四层数仓结构：

| 分层 | 含义 | 示例表 |
| --- | --- | --- |
| ODS | 原始数据层，保留源数据结构 | `ods_traffic_flow`、`ods_delivery_order`、`ods_uav_route` |
| DWD | 明细清洗层，处理缺失、重复、异常数据 | `dwd_order_detail`、`dwd_traffic_detail` |
| DWS | 汇总服务层，按区域、时段、航线聚合 | `dws_area_traffic_stats`、`dws_route_efficiency_stats` |
| ADS | 应用结果层，面向可视化和业务查询 | `ads_area_recommendation`、`ads_delivery_mode_compare` |

## 核心指标设计

### 地面交通指标

- 区域平均车速
- 区域拥堵指数
- 高峰期拥堵次数
- 道路交通事件数量
- 区域交通压力等级

### 低空物流指标

- 航线平均飞行耗时
- 航线成功率
- 航线利用率
- 无人机配送节省时间
- 低空配送可用订单数

### 协同分析指标

- 区域低空配送适配度
- 地空配送效率差值
- 区域综合推荐评分
- 起降点建设优先级
- 时段调度推荐等级

示例评分公式：

```text
区域综合推荐评分 =
  地面交通压力得分 * 0.35
  + 低空配送效率得分 * 0.30
  + 天气安全得分 * 0.20
  + 航线稳定性得分 * 0.15
```

## 功能模块规划

### 1. 数据模拟模块

使用 Python 生成模拟数据，包括交通流数据、订单数据、无人机航线数据、气象数据和区域管制数据。数据格式可以先使用 CSV 或 JSON，后续再扩展为日志流或 Kafka 消息。

### 2. HDFS 数据存储模块

按照数据主题和日期将原始数据上传至 HDFS，例如：

```text
/data/low_altitude/ods/traffic_flow/dt=2026-05-20/
/data/low_altitude/ods/delivery_order/dt=2026-05-20/
/data/low_altitude/ods/uav_route/dt=2026-05-20/
/data/low_altitude/ods/weather/dt=2026-05-20/
```

### 3. Hive 数仓模块

基于 HDFS 数据创建 Hive 外部表，并按照 ODS、DWD、DWS、ADS 分层组织 SQL 脚本，形成清晰的数据开发流程。

### 4. MapReduce 统计模块

实现若干基础批处理任务，例如：

- 统计各区域订单数量
- 统计各航线平均飞行耗时
- 统计各区域交通拥堵次数

### 5. Spark 分析模块

作为主力计算模块，完成：

- 多源数据清洗
- 订单、交通、天气、航线关联
- 地面配送与低空配送效率对比
- 区域推荐评分计算
- ADS 结果表生成

### 6. MySQL 结果库模块

存储面向页面查询的最终结果，例如：

- 区域推荐结果
- 航线效率排行
- 配送方式对比结果
- 每日交通与低空物流指标

### 7. 后端接口模块

使用 Spring Boot 提供 REST API，例如：

- `/api/overview`：平台总览指标
- `/api/area/ranking`：区域推荐排名
- `/api/route/efficiency`：航线效率排行
- `/api/delivery/compare`：地面配送与低空配送对比
- `/api/weather/risk`：天气风险分析

### 8. 前端可视化模块

使用 Vue 和 ECharts 构建分析页面，包括：

- 平台总览
- 区域交通压力分析
- 低空航线运行分析
- 配送效率对比分析
- 区域推荐评分展示
- 地图热力和航线轨迹展示

## 推荐目录结构

```text
hadoop_project/
  README.md
  data-generator/             # Python 数据模拟程序
  data-samples/               # 小规模样例数据
  hadoop-mapreduce/           # MapReduce 任务
  spark-jobs/                 # Spark 清洗与分析任务
  hive-sql/                   # Hive 建表、清洗、汇总 SQL
  backend/                    # Spring Boot 后端服务
  frontend/                   # Vue 前端项目
  docs/                       # 项目文档、架构图、字段说明
  scripts/                    # 启动、上传、调度脚本
```

## 实施路线

### 第一阶段：项目骨架与数据设计

- 确定业务场景和核心指标
- 设计数据字段和数据字典
- 编写 Python 数据模拟程序
- 生成第一批样例数据

### 第二阶段：HDFS 与 Hive 数仓建设

- 搭建 Hadoop 基础环境
- 将样例数据上传到 HDFS
- 创建 Hive ODS 外部表
- 编写 DWD 清洗 SQL
- 编写 DWS、ADS 汇总 SQL

### 第三阶段：离线计算任务开发

- 编写 MapReduce 基础统计任务
- 编写 Spark 多源关联分析任务
- 计算区域综合推荐评分
- 将结果写入 Hive ADS 层或 MySQL

### 第四阶段：后端与可视化开发

- 搭建 Spring Boot 后端服务
- 设计 MySQL 结果表
- 提供 REST API
- 搭建 Vue 前端页面
- 使用 ECharts 展示核心指标

### 第五阶段：调度与完善

- 编写 Shell 调度脚本
- 可选接入 DolphinScheduler / Azkaban
- 补充项目文档和运行截图
- 完成项目演示流程

## 环境要求

详细安装步骤请参考：[WSL2 Ubuntu 环境搭建指南](docs/environment-setup.md)。

### 基础环境

- Windows 10 / Windows 11
- JDK 8 或 JDK 11
- Python 3.9+
- Maven 3.6+
- Node.js 18+
- MySQL 8.0+
- Git

### 大数据环境

推荐使用 Linux 环境运行 Hadoop 生态组件。Windows 用户可以选择以下方式之一：

1. 使用虚拟机安装 CentOS / Ubuntu。
2. 使用 WSL2 安装 Ubuntu。
3. 使用 Docker / Docker Compose 搭建伪分布式环境。
4. 使用多台 Linux 虚拟机搭建 Hadoop 集群。

建议初期采用单机伪分布式或 Docker Compose 环境，降低搭建复杂度。

本项目推荐锁定组件版本：

- Ubuntu 22.04 LTS，WSL2 环境
- JDK 8
- Hadoop 3.3.6
- Hive 3.1.3
- Spark 3.5.6-bin-hadoop3
- Scala 2.12.x，随 Spark 预编译包使用
- MySQL 8.0.x
- Python 3.10.x
- Maven 3.6.3+
- Node.js 22 LTS
- Spring Boot 2.7.x，后端可单独使用 Java 11

## 运行方式规划

项目正式开发后，推荐按照以下流程运行：

```text
1. 启动 Hadoop、YARN、Hive、MySQL 等基础服务
2. 运行 Python 数据生成程序
3. 将原始数据上传到 HDFS
4. 执行 Hive 建表和分层 SQL
5. 执行 MapReduce 或 Spark 分析任务
6. 将 ADS 分析结果同步到 MySQL
7. 启动 Spring Boot 后端服务
8. 启动 Vue 前端页面
9. 查看智慧交通与低空物流协同分析结果
```

## 项目亮点

- 面向智慧交通和低空经济融合场景，主题具有前沿性。
- Hadoop 生态参与完整链路，不只是简单存储文件。
- 同时覆盖 HDFS、YARN、MapReduce、Spark、Hive、MySQL 和可视化开发。
- 具备完整的数据仓库分层设计，适合课程设计、毕业设计和作品集展示。
- 数据可通过 Python 模拟生成，便于在本地持续开发和演示。
- 后续可扩展实时计算、地图轨迹展示、无人机调度优化等高级能力。

## 后续扩展方向

- 接入 Kafka 和 Spark Structured Streaming，增加实时交通和无人机状态分析。
- 接入地图 API，实现真实地理坐标上的航线和热力展示。
- 使用 HBase 或 Redis 提升区域状态查询速度。
- 引入机器学习模型，预测区域拥堵程度或无人机配送时效。
- 增加低空空域安全风险评估模块。
- 增加调度系统，实现每日自动采集、计算和入库。
