# Step10.5 执行记录：Indicator Analysis Skill

## 1. 阶段目标

Step10.5 新增 `indicator-analysis-skill`，用于基于 ADS 指标解释区域、时段和航线表现。

这个 Skill 的定位不是重新计算指标，而是在 MySQL 结果表已经同步完成后，对现有指标进行确定性解释：

- 哪些区域推荐分高，主要由哪些子指标驱动。
- 哪些时段适合优先调度低空物流。
- 哪些航线表现稳定，哪些航线需要关注风险或真实飞行记录覆盖。

## 2. 新增 Skill

新增目录：

```text
skills/indicator-analysis-skill/
  SKILL.md
  scripts/
    run.sh
    analyze_indicators.py
```

## 3. 数据来源

当前版本读取 MySQL ADS 结果表：

- `area_recommendation`
- `area_overall_recommendation`
- `area_time_slot_recommendation`
- `route_efficiency_rank`

因此推荐在以下步骤之后运行：

```text
spark-analysis-skill
-> sync_ads_to_mysql
-> pipeline-status-skill
-> indicator-analysis-skill
```

## 4. 支持的分析目标

通过 `ANALYSIS_TARGET` 指定：

| 目标 | 作用 |
| --- | --- |
| `all` | 输出总览、区域、时段、航线分析 |
| `overview` | 输出指定日期整体概览 |
| `area` | 解释区域推荐分 |
| `time-slot` | 解释时段推荐分 |
| `route` | 解释航线推荐分 |

## 5. 支持参数

| 参数 | 作用 |
| --- | --- |
| `DT` | 指定日期；不传则使用 `area_recommendation` 中最新日期 |
| `AREA_ID` | 聚焦某个区域 |
| `ROUTE_ID` | 聚焦某条航线 |
| `TIME_SLOT` | 聚焦某个时段 |
| `LIMIT` | 输出排名数量，默认 `5` |
| `MYSQL_USER` | MySQL 用户 |
| `MYSQL_PASSWORD` | MySQL 密码 |
| `MYSQL_DATABASE` | MySQL 数据库 |
| `LOG_DIR` | 报告输出目录 |

## 6. 解释规则

当前采用确定性阈值规则，不调用大模型：

- 区域分析关注 `traffic_pressure_score`、`uav_efficiency_score`、`weather_safety_score`、`route_stability_score`、`airspace_safety_score`。
- 时段分析关注 `order_count`、`traffic_pressure_score`、`uav_efficiency_score`、`airspace_control_pressure_score`。
- 航线分析关注 `success_score`、`risk_safety_score`、`time_efficiency_score`、`flight_activity_score`、`data_confidence_score` 和 `metric_source`。

这样可以保证同一批数据每次得到一致的解释结果。

## 7. 输出文件

每次运行生成：

```text
logs/indicator-analysis/indicator_analysis_<RUN_ID>.md
```

报告包含：

- 运行参数。
- 指标排名表。
- 区域、时段、航线的解释性结论。

## 8. WSL 使用方式

同步代码后：

```bash
cd ~/projects/hadoop_project
chmod +x skills/*/scripts/run.sh
```

输出全部分析：

```bash
./skills/indicator-analysis-skill/scripts/run.sh
```

分析指定日期：

```bash
DT=2026-05-21 ./skills/indicator-analysis-skill/scripts/run.sh
```

聚焦区域：

```bash
ANALYSIS_TARGET=area AREA_ID=A003 DT=2026-05-21 \
  ./skills/indicator-analysis-skill/scripts/run.sh
```

聚焦时段：

```bash
ANALYSIS_TARGET=time-slot TIME_SLOT=morning_peak DT=2026-05-21 \
  ./skills/indicator-analysis-skill/scripts/run.sh
```

聚焦航线：

```bash
ANALYSIS_TARGET=route ROUTE_ID=R001 DT=2026-05-21 \
  ./skills/indicator-analysis-skill/scripts/run.sh
```

## 9. 当前边界

当前版本只做规则解释：

- 不直接查询 Hive。
- 不重新计算 Spark 特征。
- 不调用大模型。
- 不生成面向展示的长篇报告。
- 不做跨日期趋势归因。

后续可以在 `report-generation-skill` 中复用本 Skill 的输出，生成更完整的专题报告。

## 10. 验收标准

本阶段完成后应满足：

- `skills/indicator-analysis-skill/SKILL.md` 存在。
- `skills/indicator-analysis-skill/scripts/run.sh` 存在。
- `skills/indicator-analysis-skill/scripts/analyze_indicators.py` 存在。
- 支持 `ANALYSIS_TARGET`、`DT`、`AREA_ID`、`ROUTE_ID`、`TIME_SLOT`。
- 能生成 Markdown 指标解释报告。
- README 和 Step10 总计划中能找到 10.5 记录入口。
