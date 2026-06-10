# Step10.6 执行记录：Report Generation Skill

## 1. 阶段目标

Step10.6 新增 `report-generation-skill`，作为 Step10 智能体化阶段的收口能力。

该 Skill 不负责重跑数据链路，而是汇总已有结果，生成一份面向项目复盘、运行验收和智能体工作流展示的 Markdown 报告。

## 2. 新增 Skill

新增目录：

```text
skills/report-generation-skill/
  SKILL.md
  scripts/
    run.sh
    generate_report.py
```

## 3. 汇总内容

报告会尽量汇总：

- Step10 Skill 体系清单。
- `pipeline-orchestrator-skill` 的执行摘要。
- `pipeline-status-skill` 的巡检摘要。
- MySQL ADS 结果表行数和最新日期概览。
- `indicator-analysis-skill` 的指标解释报告摘录。
- 后续建议。

## 4. 输入参数

| 参数 | 作用 |
| --- | --- |
| `REPORT_TITLE` | 报告标题 |
| `REPORT_DIR` | 报告输出目录 |
| `RUN_ID` | 运行 ID |
| `REPORT_TYPE` | 报告类型 |
| `RUN_STATUS` | 生成报告前是否先运行 `pipeline-status-skill` |
| `RUN_INDICATOR` | 生成报告前是否先运行 `indicator-analysis-skill` |
| `STATUS_SUMMARY_FILE` | 指定状态检查摘要文件 |
| `INDICATOR_REPORT_FILE` | 指定指标分析报告文件 |
| `MYSQL_USER` | MySQL 用户 |
| `MYSQL_PASSWORD` | MySQL 密码 |
| `MYSQL_DATABASE` | MySQL 数据库 |

## 5. 输出文件

默认输出：

```text
logs/report-generation/report_<RUN_ID>.md
```

## 6. WSL 使用方式

同步代码后：

```bash
cd ~/projects/hadoop_project
chmod +x skills/*/scripts/run.sh
```

直接生成汇总报告：

```bash
./skills/report-generation-skill/scripts/run.sh
```

生成报告前先运行状态巡检和指标分析：

```bash
RUN_STATUS=true RUN_INDICATOR=true \
  ./skills/report-generation-skill/scripts/run.sh
```

指定已有文件：

```bash
STATUS_SUMMARY_FILE=logs/agentic-pipeline-status/status_xxx_summary.tsv \
INDICATOR_REPORT_FILE=logs/indicator-analysis/indicator_analysis_xxx.md \
./skills/report-generation-skill/scripts/run.sh
```

指定标题：

```bash
REPORT_TITLE="Step10 Agentic Data Pipeline Summary" \
  ./skills/report-generation-skill/scripts/run.sh
```

## 7. 当前边界

当前版本生成 Markdown 报告，不生成 PDF、Word 或 PPT。

当前版本不自动修复失败项，只在报告中指出失败检查和后续建议。

## 8. 验收标准

本阶段完成后应满足：

- `skills/report-generation-skill/SKILL.md` 存在。
- `skills/report-generation-skill/scripts/run.sh` 存在。
- `skills/report-generation-skill/scripts/generate_report.py` 存在。
- 能读取已有 status summary 和 indicator report。
- 能生成 `logs/report-generation/report_<RUN_ID>.md`。
- README 和 Step10 总计划中能找到 10.6 记录入口。
