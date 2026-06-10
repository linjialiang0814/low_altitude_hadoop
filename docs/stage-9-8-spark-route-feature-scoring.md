# 阶段 9.8 执行记录：Spark 航线特征与评分增强

## 1. 阶段目标

阶段 9.7 已经使用 `uav_flight_record` 替代静态航线运行指标。阶段 9.8 在此基础上增强 Spark 分析模型：不再只根据成功率和静态风险计算航线稳定性，而是构建一组可解释的航线特征，并形成航线综合推荐评分。

本阶段暂不引入 Spark MLlib。当前优先完成规则清晰、结果可解释、便于验证的特征工程，为后续机器学习模型提供基础。

## 2. 特征设计

Spark 从 Hive `dws_route_day_stats` 读取每日航线统计，构建以下特征：

| 特征 | 说明 | 计算口径 |
| --- | --- | --- |
| `success_score` | 飞行成功表现 | `success_rate * 100` |
| `risk_safety_score` | 航线风险安全性 | `(1 - (risk_level - 1) / 4) * 100` |
| `time_efficiency_score` | 飞行效率 | 按实际平均速度相对于 `55 km/h` 的比例折算，最高 100 分 |
| `flight_activity_score` | 航线活跃度 | `flight_count / 10 * 100`，最高 100 分 |
| `data_confidence_score` | 数据置信度 | 有真实飞行记录时由样本量递增；静态回退时固定为 30 分 |

## 3. 评分设计

原有稳定性评分保留：

```text
route_stability_score =
  success_score * 0.70
  + risk_safety_score * 0.30
```

新增航线综合推荐评分：

```text
route_recommend_score =
  success_score * 0.35
  + risk_safety_score * 0.20
  + time_efficiency_score * 0.20
  + flight_activity_score * 0.10
  + data_confidence_score * 0.15
```

推荐等级：

| 分数 | 等级 |
| --- | --- |
| `>= 80` | `A` |
| `>= 60` | `B` |
| `>= 40` | `C` |
| `< 40` | `D` |

## 4. 对区域推荐的影响

此前区域推荐中的 `route_stability_score` 来源于航线成功率与风险等级。阶段 9.8 起，该区域特征改为聚合起点区域下各航线的 `route_recommend_score`。

因此，区域推荐评分会间接吸收：

- 真实飞行成功率。
- 航线风险等级。
- 真实飞行效率。
- 航线使用活跃度。
- 数据样本置信度。

## 5. 输出字段

`spark_ads_route_efficiency_rank`、MySQL `route_efficiency_rank` 和后端航线排行接口新增：

- `success_score`
- `risk_safety_score`
- `time_efficiency_score`
- `flight_activity_score`
- `data_confidence_score`
- `route_recommend_score`
- `route_recommend_level`

原有字段仍保留：

- `route_stability_score`
- `flight_count`
- `successful_flight_count`
- `failed_flight_count`
- `metric_source`

## 6. 涉及文件

- `spark-jobs/area_recommendation_job.py`
- `spark-jobs/sync_ads_to_mysql.py`
- `scripts/spark/check_spark_results.sh`
- `scripts/mysql/init_result_tables.sql`
- `scripts/mysql/check_result_tables.sh`
- `backend/src/main/java/com/lowaltitude/backend/service/AnalysisService.java`
- `frontend/src/charts.js`
- `frontend/src/App.vue`

## 7. WSL 执行步骤

阶段 9.7 已验证成功后，不需要重新生成数据或重跑 Hive。同步代码到 WSL 后执行：

```bash
cd ~/projects/hadoop_project

./scripts/spark/run_area_recommendation.sh
./scripts/spark/check_spark_results.sh

./scripts/mysql/init_result_tables.sh
./scripts/spark/sync_ads_to_mysql.sh
./scripts/mysql/check_result_tables.sh
```

`init_result_tables.sh` 会重建 MySQL 结果表。当前开发阶段可以执行。

如需验证后端与前端：

```bash
./scripts/backend/run_backend.sh
./scripts/frontend/run_frontend.sh
```

接口检查：

```bash
curl "http://localhost:8081/api/routes/efficiency?dt=2026-05-20&limit=10"
```

## 8. 验证预期

运行 `./scripts/spark/check_spark_results.sh` 后：

- `spark_ads_route_efficiency_rank` 包含新增特征字段。
- 各特征分数位于 `0-100` 范围。
- `metric_source = flight_record` 的航线置信度通常高于静态回退航线。
- 航线按照 `route_recommend_score` 排序。
- 区域推荐评分可能与 9.7 结果存在合理变化。

前端验证：

- 原“航线稳定性排行”标题变为“航线综合推荐排行”。
- 条形图使用 `route_recommend_score` 展示航线排序。

## 9. 后续方向

当前特征工程已经为 Spark MLlib 做好准备。后续可以选择：

- 使用历史飞行记录预测实际飞行耗时。
- 使用天气、空域管制、载重、距离和时段预测任务成功概率。
- 为地图增加航线推荐分、动态成功率和航线筛选。
