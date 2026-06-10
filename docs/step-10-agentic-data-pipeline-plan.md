# Step10 计划：Agentic Data Pipeline Skill 化

## 1. Step10 定位

Step10 是项目从“传统 Hadoop 数据开发平台”升级为“智能体驱动的数据开发平台原型”的独立阶段。

前面阶段已经完成数据生成、HDFS 接入、Hive 数仓、MapReduce、Spark 分析、MySQL 同步、后端接口、前端地图和 Parquet 优化。Step10 不再优先新增业务表或指标，而是把这些能力封装为智能体可以识别、调用、组合和诊断的 Skill。

可以理解为：

```text
Hadoop / Hive / Spark / MySQL 是数据处理底座
数据流向是业务主线
Skill 是智能体可调用的标准能力
Orchestrator 是后续智能体编排入口
```

## 2. 阶段目标

Step10 的目标是建立一套面向数据开发流程的 Skill 体系：

- 将已有脚本封装为标准 Skill。
- 按数仓分层和数据流向梳理 Skill 能力边界。
- 为后续智能体编排、自动诊断、自然语言问数和报告生成打基础。
- 让项目创新点从“使用 AI 问答”提升为“将 AI 放入数据开发流程”。

## 3. 子阶段划分

| 子阶段 | 名称 | 目标 | 状态 |
| --- | --- | --- | --- |
| 10.1 | 核心 Skill 标准结构 | 创建 5 个核心 Skill，并为每个 Skill 提供 `SKILL.md` 与 `scripts/run.sh` | 已完成 |
| 10.2 | Skill 能力地图与数据流向映射 | 按数仓分层和数据流向梳理 Skill 体系，明确能力边界和调用顺序 | 已完成 |
| 10.3 | Pipeline Orchestrator Skill | 串联多个 Skill，形成一键化数据开发工作流 | 已完成 |
| 10.4 | Pipeline Status / Job Monitor Skill | 统一检查 HDFS、Hive、Spark、MySQL、后端接口状态 | 已完成 |
| 10.5 | Indicator Analysis Skill | 基于 ADS 指标解释区域、时段、航线表现变化 | 已完成 |
| 10.6 | Report Generation Skill | 生成运行摘要、质量报告、专题分析报告 | 已完成 |

## 4. 10.1 已完成内容

已创建 5 个核心 Skill：

| Skill | 负责环节 | 当前实现 |
| --- | --- | --- |
| `data-generation-skill` | 深圳低空物流模拟数据生成 | 调用 `data-generator/generate_all.py` 与 `validate_generated_data.py` |
| `data-ingestion-skill` | 原始数据上传 HDFS ODS | 调用 HDFS 初始化、上传、列表查看脚本 |
| `dwd-quality-skill` | DWD 数据质量检查 | 调用 Hive 质量检查、空域、飞行记录、时段汇总检查脚本 |
| `hive-warehouse-skill` | Hive ODS/DWD/DWS/ADS 建表与装载 | 调用 `scripts/hive/run_all_hive.sh` |
| `spark-analysis-skill` | Spark ADS 主分析任务 | 调用 Spark 主分析和结果检查脚本 |

## 4.1 收口补齐内容

Step10 收口检查时补齐了 `mysql-sync-skill`，用于将 Spark ADS 结果同步到 MySQL 服务层。

补齐原因：

- `pipeline-status-skill`、`indicator-analysis-skill`、`report-generation-skill` 都会读取 MySQL 结果表。
- 如果 MySQL 同步仍停留在普通脚本层，Agentic Pipeline 在 Spark ADS 到服务层之间会缺少一个可调用 Skill。
- 补齐后，主执行链路可以完整表达为：

```text
generation -> ingestion -> hive -> quality -> spark -> mysql-sync
```

因此 `mysql-sync-skill` 作为 Step10 收口补缺内容纳入已实现 Skill 体系。

每个 Skill 使用统一结构：

```text
skills/
  sample-skill/
    SKILL.md
    scripts/
      run.sh
    references/
    assets/
```

当前第一版先保留必要文件：

```text
SKILL.md
scripts/run.sh
```

`references/` 和 `assets/` 将在后续 Skill 需要质量规则、字段契约、指标解释规则或报告模板时再补充。

## 5. Step10 设计原则

### 5.1 按数仓分层组织能力

Skill 不应只按脚本目录罗列，而应能映射到数仓层级：

```text
Data Source -> ODS -> DWD -> DWS -> ADS -> Agent
```

这样可以让每个 Skill 的职责与数据所在层级对应起来。

### 5.2 按数据流向确定执行顺序

数据开发链路天然有顺序：

```text
生成/接入 -> 存储 -> 清洗 -> 汇总 -> 分析 -> 服务 -> 展示/报告
```

后续 Orchestrator 应按数据流向组合 Skill，而不是让智能体随意调用。

### 5.3 执行与分析分离

第一类 Skill 负责执行：

```text
generate / ingest / build / analyze / sync
```

第二类 Skill 负责理解：

```text
quality diagnosis / indicator explanation / report generation / decision advice
```

这有利于后续将项目从“能跑”升级到“能解释、能诊断、能建议”。

## 6. 后续重点

Step10 后续最重要的不是继续堆很多 Skill，而是逐步补齐三层能力：

```text
Skill 定义层：说明能力、输入、输出、依赖和失败处理
Skill 执行层：稳定调用已有 Hadoop/Hive/Spark/MySQL 脚本
Agent 编排层：根据用户目标选择 Skill、抽取参数、组合执行、汇总结果
```

Step10 主体 Skill 体系已经形成，后续可以继续扩展 `failure-diagnosis-skill` 和 `agent-query-skill`。
