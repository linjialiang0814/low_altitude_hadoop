# Step11.1 执行记录：统一执行入口与工程化运行手册

## 1. 阶段目标

随着项目从 MVP 扩展到数据质量、空域管制、真实飞行记录、Spark 特征评分、地图展示、Parquet 表格式和 Step10 Skill 化，执行链路已经变长。Step11.1 的目标是把这条链路沉淀成稳定的统一入口，降低日常重跑、验收和排错成本。

本阶段不重新实现业务逻辑，而是在 `scripts/pipeline/` 下增加工程入口，复用已有脚本和 Step10 Skills。

## 2. 本阶段新增内容

| 文件 | 作用 |
| --- | --- |
| `scripts/pipeline/check_environment.sh` | 检查 WSL 中 Java、Hadoop、Hive、Spark、MySQL、Python、Maven、Node 等命令和关键配置文件 |
| `scripts/pipeline/run_full_pipeline.sh` | 统一执行完整数据链路，默认调用 Step10 Pipeline Orchestrator Skill，并在结束后执行状态检查和报告生成 |
| `scripts/pipeline/run_status_report.sh` | 只做链路状态检查、指标分析和报告生成，适合验收或演示前快速确认 |
| `scripts/pipeline/reset_demo_data.sh` | 清理演示数据产物，支持 HDFS、Hive、MySQL、本地样例数据和日志，默认只预览不删除 |

## 3. 与 Step10 Skills 的关系

Step11.1 是面向工程运行的统一入口，Step10 是面向智能体能力封装的 Skill 系统。两者关系如下：

```text
scripts/pipeline/run_full_pipeline.sh
  -> skills/pipeline-orchestrator-skill
       -> data-generation-skill
       -> data-ingestion-skill
       -> hive-warehouse-skill
       -> dwd-quality-skill
       -> spark-analysis-skill
       -> mysql-sync-skill
  -> skills/pipeline-status-skill
  -> skills/report-generation-skill
```

也就是说，Step11.1 负责“统一怎么运行”，Step10 负责“每个能力如何被智能体调用”。

## 4. WSL 中需要执行的操作

如果你仍然采用 Windows 工作区编辑、WSL 项目目录运行的方式，先同步新增文件：

```bash
cd ~/projects/hadoop_project

cp -r /mnt/c/Users/lin/Desktop/hadoop_project/scripts .
cp -r /mnt/c/Users/lin/Desktop/hadoop_project/docs .
cp -r /mnt/c/Users/lin/Desktop/hadoop_project/skills .
cp /mnt/c/Users/lin/Desktop/hadoop_project/README.md .

chmod +x scripts/pipeline/*.sh
chmod +x skills/*/scripts/run.sh
```

先做语法检查：

```bash
bash -n scripts/pipeline/check_environment.sh
bash -n scripts/pipeline/run_full_pipeline.sh
bash -n scripts/pipeline/run_status_report.sh
bash -n scripts/pipeline/reset_demo_data.sh
```

## 5. 推荐运行方式

### 5.1 环境预检

```bash
./scripts/pipeline/check_environment.sh
```

默认只检查命令、环境变量和关键文件，不连接 HDFS、Hive、MySQL 服务。

如果希望同时检查服务可用性：

```bash
CHECK_SERVICES=true ./scripts/pipeline/check_environment.sh
```

### 5.2 完整重跑链路

如果要从数据生成开始完整重跑：

```bash
PIPELINE_MODE=full ./scripts/pipeline/run_full_pipeline.sh
```

如果已经有最新数据，只想从 HDFS 上传、Hive、质量检查、Spark、MySQL 同步开始：

```bash
PIPELINE_MODE=refresh-existing-data ./scripts/pipeline/run_full_pipeline.sh
```

如果只想从 Hive 到 Spark 重新计算：

```bash
PIPELINE_MODE=hive-to-spark ./scripts/pipeline/run_full_pipeline.sh
```

### 5.3 只做验收检查和报告

后端已经启动时，可以运行：

```bash
./scripts/pipeline/run_status_report.sh
```

如果后端没有启动，可以先跳过 backend 检查：

```bash
STATUS_CHECKS=hdfs,hive,spark,mysql,storage ./scripts/pipeline/run_status_report.sh
```

### 5.4 清理演示数据

先预览将要清理的内容：

```bash
./scripts/pipeline/reset_demo_data.sh
```

确认无误后再真正执行：

```bash
DRY_RUN=false CONFIRM_RESET=true ./scripts/pipeline/reset_demo_data.sh
```

默认会清理：

```text
HDFS 项目根目录：/data/low_altitude
Hive 数据库：low_altitude_logistics
MySQL 结果表数据
```

默认不会清理本地 `data-samples/raw/` 和 `logs/`。如需一起清理：

```bash
DRY_RUN=false CONFIRM_RESET=true RESET_LOCAL_RAW=true RESET_LOGS=true ./scripts/pipeline/reset_demo_data.sh
```

## 6. 常用参数

| 参数 | 默认值 | 说明 |
| --- | --- | --- |
| `PIPELINE_MODE` | `full` | 编排模式，支持 `full`、`refresh-existing-data`、`hive-to-spark`、`quality-only`、`spark-only`、`hive-only` |
| `PIPELINE_STAGES` | 空 | 手动指定阶段，例如 `hive,quality,spark,mysql-sync` |
| `RUN_ENV_CHECK` | `true` | 是否在完整链路前执行环境预检 |
| `RUN_STATUS_AFTER` | `true` | 完整链路结束后是否执行状态检查 |
| `RUN_REPORT_AFTER` | `true` | 完整链路结束后是否生成报告 |
| `STATUS_CHECKS` | `hdfs,hive,spark,mysql` | 状态检查范围 |
| `STATUS_STRICT` | `true` / `false` | 检查失败时是否让脚本失败退出 |
| `RUN_ID` | 当前时间 | 本次运行 ID，用于串联日志 |
| `DRY_RUN` | `true` | `reset_demo_data.sh` 是否只预览 |
| `CONFIRM_RESET` | `false` | `reset_demo_data.sh` 真正执行时必须显式设置为 `true` |
| `RESET_HDFS` | `true` | 是否清理 HDFS 项目根目录 |
| `RESET_HIVE` | `true` | 是否删除 Hive 项目数据库 |
| `RESET_MYSQL` | `true` | 是否清空 MySQL 结果表 |
| `RESET_LOCAL_RAW` | `false` | 是否清理本地生成的 raw CSV |
| `RESET_LOGS` | `false` | 是否清理运行日志 |

## 7. 日志产出

| 目录 | 内容 |
| --- | --- |
| `logs/engineering/` | 环境预检结果 |
| `logs/agentic-pipeline/` | Pipeline Orchestrator Skill 执行日志 |
| `logs/agentic-pipeline-status/` | HDFS、Hive、Spark、MySQL、后端等状态检查日志 |
| `logs/indicator-analysis/` | 指标解释与分析报告 |
| `logs/report-generation/` | 汇总 Markdown 报告 |

## 8. 当前完成情况

当前阶段已经完成统一入口第一版：

1. 环境预检入口已建立。
2. 完整链路入口已建立。
3. 状态检查与报告入口已建立。
4. 演示数据重置入口已建立，并采用 dry-run + 显式确认的保护机制。
5. 入口脚本复用 Step10 Skills，避免重复维护业务逻辑。
6. 文档已补充 WSL 同步、语法检查、运行参数和日志位置。

## 9. 验收与查漏补缺

| 验收项 | 当前状态 | 说明 |
| --- | --- | --- |
| 统一入口 | 已完成 | `run_full_pipeline.sh` 可按 `PIPELINE_MODE` 调用完整或局部链路 |
| 环境预检 | 已完成 | `check_environment.sh` 可检查命令、环境变量、关键配置和项目文件 |
| 验收报告 | 已完成 | `run_status_report.sh` 可复用 status、indicator、report Skills |
| 演示数据重置 | 已完成 | `reset_demo_data.sh` 默认 dry-run，真实执行需要 `CONFIRM_RESET=true` |
| WSL 操作说明 | 已完成 | 文档包含同步、授权、语法检查和运行命令 |
| 性能基线 | 待 Step11.2 | 工程入口已稳定，下一步应补资源参数和性能画像 |

Step11.1 当前可以收口。后续不建议继续在统一入口上堆功能，而应把性能、诊断、调度等能力拆成 Step11.2、Step11.3 等独立增强。

## 10. 后续扩展方向

后续可以继续增强：

1. 增加 `run_frontend_backend.sh` 或服务管理脚本，用于更方便地启动后端和前端。
2. 增加失败诊断入口，对 Hadoop、Hive、Spark、MySQL 常见错误做规则化分析。
3. 增加 `pipeline_config.yaml`，把运行参数从环境变量升级为配置文件。
4. 接入 cron、DolphinScheduler 或 Airflow，把统一入口进一步升级为调度任务。
5. 将 `reset_demo_data.sh` 与后续一键重跑脚本组合，形成“清理 -> 重建 -> 验收 -> 报告”的完整演示刷新流程。
