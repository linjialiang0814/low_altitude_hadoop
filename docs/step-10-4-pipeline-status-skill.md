# Step10.4 执行记录：Pipeline Status / Job Monitor Skill

## 1. 阶段目标

Step10.4 新增 `pipeline-status-skill`，用于统一检查数据开发链路当前状态。

与 `pipeline-orchestrator-skill` 不同，Status Skill 不负责重跑任务，而是做只读巡检：

- HDFS ODS 路径是否存在。
- Hive ODS/DWD/DWS/ADS 表是否可查询。
- Spark ADS 结果是否存在。
- MySQL 结果表是否有数据。
- 后端 API 是否可访问。
- 可选检查 Hive 表格式和 YARN 应用状态。

## 2. 新增 Skill

新增目录：

```text
skills/pipeline-status-skill/
  SKILL.md
  scripts/
    run.sh
```

## 3. 检查项

通过 `STATUS_CHECKS` 指定检查项，默认：

```text
hdfs,hive,spark,mysql,backend
```

支持：

| 检查项 | 作用 |
| --- | --- |
| `hdfs` | 检查 HDFS 项目根目录和 ODS 表路径 |
| `hive` | 检查 Hive 核心表行数和 DWD 质量摘要 |
| `spark` | 检查 Spark ADS 表行数和推荐结果 |
| `mysql` | 检查 MySQL 结果表行数 |
| `backend` | 检查后端 API 是否可访问 |
| `storage` | 检查 Hive 表存储格式 |
| `yarn` | 查看 YARN application 列表 |

## 4. 执行策略

每个检查项独立执行：

- 单个检查失败不会影响后续检查继续执行。
- 每个检查都有独立日志。
- 最后统一输出 summary。
- 默认 `STATUS_STRICT=true`，只要存在失败检查，脚本最终返回非 0。
- 如果只是收集诊断证据，可以设置 `STATUS_STRICT=false`。

## 5. 输出文件

每次运行会生成：

```text
logs/agentic-pipeline-status/status_<RUN_ID>_summary.tsv
logs/agentic-pipeline-status/status_<RUN_ID>_report.md
logs/agentic-pipeline-status/status_<RUN_ID>_<check>.log
```

摘要文件字段：

```text
check	status	duration_seconds	log_file
```

## 6. WSL 使用方式

同步代码后：

```bash
cd ~/projects/hadoop_project
chmod +x skills/*/scripts/run.sh
```

默认巡检：

```bash
./skills/pipeline-status-skill/scripts/run.sh
```

只检查 HDFS、Hive、Spark：

```bash
STATUS_CHECKS=hdfs,hive,spark \
  ./skills/pipeline-status-skill/scripts/run.sh
```

检查指定日期 Spark ADS：

```bash
DT=2026-05-21 STATUS_CHECKS=spark \
  ./skills/pipeline-status-skill/scripts/run.sh
```

检查表格式：

```bash
STATUS_CHECKS=storage \
  ./skills/pipeline-status-skill/scripts/run.sh
```

收集所有诊断信息但不因失败中断外层流程：

```bash
STATUS_STRICT=false STATUS_CHECKS=hdfs,hive,spark,mysql,backend,storage,yarn \
  ./skills/pipeline-status-skill/scripts/run.sh
```

## 7. 与 Orchestrator 的关系

推荐组合：

```text
pipeline-orchestrator-skill
-> pipeline-status-skill
```

前者负责执行，后者负责验证。

未来可以在 `pipeline-orchestrator-skill` 末尾自动调用 Status Skill，形成“运行 + 巡检”的闭环。

## 8. 当前边界

当前 Status Skill 只做状态检查，不做自动修复：

- 不自动重启 Hadoop/Hive/Spark/MySQL。
- 不自动补分区。
- 不自动重新同步 MySQL。
- 不自动诊断日志根因。

失败根因识别适合在后续 `failure-diagnosis-skill` 中实现。

## 9. 验收标准

本阶段完成后应满足：

- `skills/pipeline-status-skill/SKILL.md` 存在。
- `skills/pipeline-status-skill/scripts/run.sh` 存在。
- 支持 `STATUS_CHECKS` 和 `STATUS_STRICT`。
- 能输出 summary、report 和单项日志。
- README 和 Step10 总计划中能找到 10.4 记录入口。
