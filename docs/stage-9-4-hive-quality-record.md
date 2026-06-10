# 阶段 9.4 执行记录：Hive 数仓质量增强

## 1. 阶段目标

本阶段目标是增强 Hive 数仓的数据质量治理能力，重点放在 DWD 清洗规则和质量统计体系上。

本阶段分两步推进。

9.4.1：

```text
DWD 异常清洗增强
→ 数据质量明细报告增强
→ 数据质量汇总表
→ 重复主键校验
→ 时间格式校验
→ dt 分区一致性校验
```

9.4.2：

```text
DWS 增加时段粒度
→ 区域综合时段统计
→ 空域管制时段统计
→ 时段粒度验证脚本
```

暂不推进：

```text
TextFile / CSV → Parquet 主链路迁移
Spark 评分模型改造
```

这些内容会在后续 9.x 阶段单独推进，避免一次改动过大。

## 2. 当前完成内容

### 2.1 DWD 清洗规则增强

已增强：

```text
hive-sql/dwd/02_load_dwd_tables.sql
```

新增清洗约束：

| 表 | 增强规则 |
| --- | --- |
| `dwd_traffic_flow` | `record_time` 必须符合 `yyyy-MM-dd HH:mm:ss`，且日期等于分区 `dt` |
| `dwd_delivery_order` | `order_time` 必须符合 `yyyy-MM-dd HH:mm:ss`，且日期等于分区 `dt` |
| `dwd_weather` | `record_time` 必须符合 `yyyy-MM-dd HH:mm:ss`，且日期等于分区 `dt` |
| `dwd_airspace_control` | `start_time`、`end_time` 必须符合时间格式，`start_time` 日期等于 `dt`，且 `end_time > start_time` |

这样 DWD 不再只处理空值、枚举、数值范围，也开始治理事实表时间质量和分区一致性。

### 2.2 数据质量明细报告增强

已增强：

```text
hive-sql/dwd/03_quality_report.sql
```

新增规则类型：

| 规则类型 | 示例规则 |
| --- | --- |
| 重复主键 | `ORDER_DUPLICATE_KEY`、`WEATHER_DUPLICATE_KEY` |
| 时间格式 | `ORDER_TIME_FORMAT`、`AIRSPACE_TIME_FORMAT` |
| 分区一致性 | `ORDER_DT_CONSISTENCY`、`TRAFFIC_DT_CONSISTENCY` |

覆盖表：

```text
ods_dim_area
ods_uav_route
ods_traffic_flow
ods_delivery_order
ods_weather
ods_airspace_control
```

### 2.3 数据质量汇总表

新增：

```text
hive-sql/dwd/04_quality_summary.sql
```

新增 Hive 表：

```text
dwd_data_quality_summary
```

字段：

| 字段 | 说明 |
| --- | --- |
| `layer_name` | 检查层级 |
| `table_name` | 表名 |
| `dt` | 分区日期或 `__all__` |
| `rule_count` | 规则数 |
| `abnormal_rule_count` | 异常规则数 |
| `high_abnormal_rule_count` | high 级异常规则数 |
| `total_abnormal_count` | 异常总数 |
| `max_abnormal_rate` | 最大异常比例 |
| `quality_status` | `passed`、`warning`、`blocked` |
| `report_time` | 统计时间 |

质量状态规则：

| 状态 | 含义 |
| --- | --- |
| `passed` | 无异常规则 |
| `warning` | 存在非 high 级异常 |
| `blocked` | 存在 high 级异常 |

### 2.4 运行链路接入

已更新：

```text
scripts/hive/run_all_hive.sh
```

执行顺序中新增：

```text
dwd/03_quality_report.sql
dwd/04_quality_summary.sql
```

### 2.5 质量检查脚本

新增：

```text
hive-sql/99_check_data_quality.sql
scripts/hive/check_data_quality.sh
```

用途：

- 查看质量明细表和汇总表行数。
- 查看非 `passed` 的表和分区。
- 查看异常明细规则。
- 单独汇总重复主键、时间格式、分区一致性规则。

### 2.6 DWS 时段粒度表

已新增：

```text
hive-sql/dws/01_create_dws_tables.sql
hive-sql/dws/02_load_dws_tables.sql
```

新增 DWS 表：

```text
dws_area_time_slot_stats
dws_airspace_control_time_slot_stats
```

#### dws_area_time_slot_stats

粒度：

```text
area_id + dt + time_slot
```

核心字段：

| 字段 | 说明 |
| --- | --- |
| `order_count` | 区域时段订单数 |
| `uav_available_order_count` | 区域时段低空可配送订单数 |
| `avg_ground_time_min` | 地面平均预计配送耗时 |
| `avg_uav_time_min` | 低空平均预计配送耗时 |
| `avg_saved_time_min` | 平均节省时间 |
| `avg_congestion_index` | 平均拥堵指数 |
| `avg_weather_risk_level` | 平均天气风险 |
| `control_count` | 空域管制次数 |
| `forbidden_count` | 禁飞次数 |
| `control_pressure_score` | 空域管制压力得分 |

用途：

- 支撑早高峰、晚高峰、夜间等时段分析。
- 为后续 Spark 按 `dt` 和 `time_slot` 做特征分析铺底。
- 为前端新增时段切换控件和趋势图做准备。

#### dws_airspace_control_time_slot_stats

粒度：

```text
area_id + dt + time_slot
```

核心字段：

| 字段 | 说明 |
| --- | --- |
| `control_count` | 管制总数 |
| `limited_count` | 限飞次数 |
| `forbidden_count` | 禁飞次数 |
| `temporary_count` | 临时管制次数 |
| `avg_impact_level` | 平均影响等级 |
| `max_impact_level` | 最大影响等级 |
| `control_pressure_score` | 空域管制压力得分 |

用途：

- 独立观察不同时段的空域约束。
- 后续可以直接用于地图上的时段化空域热力展示。

### 2.7 DWS 时段检查脚本

新增：

```text
hive-sql/99_check_dws_time_slot.sql
scripts/hive/check_dws_time_slot.sh
```

用途：

- 查看时段 DWS 表行数。
- 查看每日每时段区域覆盖数、订单数、拥堵指数、管制次数。
- 查看早晚高峰高压力区域。
- 查看存在管制的区域时段。

## 3. WSL 执行步骤

同步代码：

```bash
cd ~/projects/hadoop_project

cp -r /mnt/c/Users/lin/Desktop/hadoop_project/hive-sql .
cp -r /mnt/c/Users/lin/Desktop/hadoop_project/scripts .
cp -r /mnt/c/Users/lin/Desktop/hadoop_project/docs .
cp /mnt/c/Users/lin/Desktop/hadoop_project/README.md .
```

处理脚本格式：

```bash
dos2unix scripts/hive/*.sh
chmod +x scripts/hive/*.sh
```

运行 Hive 全链路：

```bash
./scripts/hive/run_all_hive.sh
```

单独查看质量报告：

```bash
./scripts/hive/check_data_quality.sh
```

单独查看 DWS 时段表：

```bash
./scripts/hive/check_dws_time_slot.sh
```

也可以直接查询汇总表：

```bash
hive --hiveconf hive.execution.engine=mr -e "
USE low_altitude_logistics;
SELECT layer_name, table_name, dt, quality_status, abnormal_rule_count, high_abnormal_rule_count, total_abnormal_count, max_abnormal_rate
FROM dwd_data_quality_summary
ORDER BY table_name, dt;
"
```

## 4. 预期结果

使用干净数据时：

```text
大部分表的 quality_status 应为 passed
```

使用 `--anomaly-rate 0.02` 生成异常数据时：

```text
部分 ODS 表可能出现 warning 或 blocked
DWD 表仍应能继续产出可用数据
后续 DWS/ADS/Spark 链路不应被轻易破坏
```

## 5. 当前边界

本阶段暂不做：

1. Parquet 主链路迁移。
2. Spark 评分模型改造。
3. 质量报告同步到 MySQL。
4. DWS 时段表同步到 MySQL。
5. 前端质量看板和时段分析图表。

## 6. 后续建议

下一步建议进入 9.5：

```text
Spark 分析能力增强
```

建议推进：

```text
Spark 增加 dt 参数
Spark SQL 改造或补充
读取 dws_airspace_control_day_stats / dws_area_time_slot_stats
区域推荐评分加入空域管制特征
```

这会让 9.3 和 9.4 产生的新表真正进入主分析模型。
