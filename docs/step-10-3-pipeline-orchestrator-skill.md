# Step10.3 执行记录：Pipeline Orchestrator Skill

## 1. 阶段目标

Step10.3 在 10.1 的 5 个核心 Skill 和 10.2 的能力地图基础上，新增 `pipeline-orchestrator-skill`，用于按数据流向串联多个 Skill，形成可复用的一键化数据开发工作流。

当前阶段的目标不是替代调度平台，也不是引入复杂 DAG 引擎，而是先形成一个轻量、可解释、可扩展的编排入口。

## 2. 新增 Skill

新增目录：

```text
skills/pipeline-orchestrator-skill/
  SKILL.md
  scripts/
    run.sh
```

该 Skill 负责调用：

- `data-generation-skill`
- `data-ingestion-skill`
- `hive-warehouse-skill`
- `dwd-quality-skill`
- `spark-analysis-skill`
- `mysql-sync-skill`

## 3. 编排模式

`pipeline-orchestrator-skill` 支持两种编排方式。

### 3.1 预设模式

通过 `PIPELINE_MODE` 指定：

| 模式 | 执行阶段 | 使用场景 |
| --- | --- | --- |
| `full` | `generation,ingestion,hive,quality,spark,mysql-sync` | 全量重跑主链路并同步 MySQL |
| `refresh-existing-data` | `ingestion,hive,quality,spark,mysql-sync` | 已有本地 raw CSV，只刷新 HDFS 到 MySQL |
| `hive-to-spark` | `hive,quality,spark,mysql-sync` | 已上传 ODS，只重跑 Hive、Spark 和 MySQL 同步 |
| `quality-only` | `quality` | 只检查数仓质量 |
| `spark-only` | `spark` | 只重跑 Spark ADS |
| `hive-only` | `hive` | 只重跑 Hive 数仓 |

### 3.2 自定义阶段

通过 `PIPELINE_STAGES` 精确指定阶段列表。该参数优先级高于 `PIPELINE_MODE`：

```bash
PIPELINE_STAGES=hive,quality,spark \
  ./skills/pipeline-orchestrator-skill/scripts/run.sh
```

支持阶段：

- `generation`
- `ingestion`
- `hive`
- `quality`
- `spark`
- `mysql-sync`

## 4. 参数传递

Orchestrator 不重新定义所有子 Skill 参数，而是把当前环境变量传递给子 Skill。

常用参数包括：

| 参数 | 作用 |
| --- | --- |
| `START_DATE`、`DAYS`、`ANOMALY_RATE` | 控制数据生成 |
| `LOCAL_RAW_DIR`、`HDFS_ROOT` | 控制 HDFS 上传 |
| `DATABASE` | 控制 Hive/Spark 数据库 |
| `DT` | 控制 Spark 指定日期分区 |
| `CHECK_STORAGE`、`CHECK_RESULTS` | 控制质量和 Spark 结果检查 |
| `SPARK_MASTER`、`SPARK_DEPLOY_MODE` | 控制 Spark 提交方式 |

## 5. 日志与摘要

每次运行会生成：

```text
logs/agentic-pipeline/pipeline_<RUN_ID>.log
logs/agentic-pipeline/pipeline_<RUN_ID>_summary.tsv
```

摘要文件包含：

```text
stage	status	duration_seconds	script
```

如果某个阶段失败，Orchestrator 会立即停止，返回非 0 状态码，并在日志中保留失败阶段的输出。

## 6. WSL 使用方式

同步代码到 WSL 后：

```bash
cd ~/projects/hadoop_project
chmod +x skills/*/scripts/run.sh
```

全量运行：

```bash
./skills/pipeline-orchestrator-skill/scripts/run.sh
```

已有数据，只从 HDFS 上传开始：

```bash
PIPELINE_MODE=refresh-existing-data \
  ./skills/pipeline-orchestrator-skill/scripts/run.sh
```

只重跑 Hive、质量检查和 Spark：

```bash
PIPELINE_STAGES=hive,quality,spark \
  ./skills/pipeline-orchestrator-skill/scripts/run.sh
```

异常数据验证：

```bash
ANOMALY_RATE=0.02 PIPELINE_MODE=full \
  ./skills/pipeline-orchestrator-skill/scripts/run.sh
```

指定日期 Spark 分区重算：

```bash
DT=2026-05-21 PIPELINE_STAGES=spark \
  ./skills/pipeline-orchestrator-skill/scripts/run.sh
```

## 7. 当前边界

当前 Orchestrator 是轻量 Shell 编排，暂不包含：

- DAG 依赖图解析。
- 并行执行。
- 失败自动修复。
- 后端与前端健康检查 Skill。
- 面向智能体读取的 JSON 结果输出。

这些能力适合在 10.4 之后逐步补齐。

## 8. 验收标准

本阶段完成后应满足：

- `skills/pipeline-orchestrator-skill/SKILL.md` 存在。
- `skills/pipeline-orchestrator-skill/scripts/run.sh` 存在。
- 支持 `PIPELINE_MODE` 和 `PIPELINE_STAGES`。
- 能按顺序调用 10.1 的 5 个核心 Skill。
- 能输出日志和阶段摘要。
- README 和 Step10 总计划中能找到 10.3 记录入口。
