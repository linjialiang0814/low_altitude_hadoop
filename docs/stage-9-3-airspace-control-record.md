# 阶段 9.3 执行记录：空域管制数据接入

## 1. 阶段目标

本阶段目标是新增 `airspace_control` 空域管制数据，让低空物流分析从“航线、天气、订单”进一步扩展到“空域约束”。

第一版建设范围：

```text
Python 生成 airspace_control.csv
→ HDFS 按 dt 分区上传
→ Hive ODS 外部表
→ Hive DWD 清洗表
→ Hive DWS 区域日粒度管制统计
→ 数据质量报告覆盖空域管制表
```

本阶段暂不直接改造 Spark 区域推荐评分。原因是先让新表稳定进入数仓，再在下一步把 `control_pressure_score` 作为特征纳入 Spark 分析，风险更低、边界更清晰。

## 2. 新增数据表

文件：

```text
data-samples/raw/airspace_control.csv
```

字段：

| 字段 | 说明 |
| --- | --- |
| `control_id` | 管制记录 ID |
| `area_id` | 管制区域 |
| `control_type` | 管制类型：`limited`、`forbidden`、`temporary` |
| `start_time` | 管制开始时间 |
| `end_time` | 管制结束时间 |
| `time_slot` | 所属时段 |
| `impact_level` | 影响等级，1-5 |
| `description` | 管制说明 |
| `dt` | 分区日期 |

## 3. 当前完成内容

### 3.1 数据生成器

已增强 `data-generator/generate_all.py`：

| 参数 | 说明 |
| --- | --- |
| `--controls-per-day` | 每天空域管制记录数，默认 `18` |

生成逻辑：

- 交通枢纽、商务区、医院区域更容易出现管制。
- 管制类型包括限飞、禁飞、临时管制。
- 管制影响等级根据管制类型和随机扰动生成。
- 记录按 `dt` 分区，适配 HDFS 和 Hive。
- 可控异常注入已覆盖 `airspace_control`。

### 3.2 HDFS 上传

已更新 `scripts/hdfs/upload_raw_data.sh`：

```text
/data/low_altitude/ods/airspace_control/dt=yyyy-MM-dd/airspace_control.csv
```

### 3.3 Hive ODS/DWD

已新增：

```text
ods_airspace_control
dwd_airspace_control
```

DWD 清洗规则：

- 过滤空 `control_id`。
- 校验 `area_id` 必须存在于 `dwd_dim_area`。
- 校验 `control_type` 必须为 `limited`、`forbidden`、`temporary`。
- 校验 `time_slot` 必须为合法时段。
- 修正 `impact_level` 到 1-5。
- 过滤结束时间不晚于开始时间的数据。

### 3.4 Hive DWS

已新增：

```text
dws_airspace_control_day_stats
```

核心指标：

| 指标 | 说明 |
| --- | --- |
| `control_count` | 区域当日管制总数 |
| `limited_count` | 限飞次数 |
| `forbidden_count` | 禁飞次数 |
| `temporary_count` | 临时管制次数 |
| `avg_impact_level` | 平均影响等级 |
| `max_impact_level` | 最大影响等级 |
| `control_pressure_score` | 空域管制压力得分 |

### 3.5 数据质量报告

`dwd_data_quality_report` 已新增对 `ods_airspace_control` 的规则检查：

- 必填字段检查。
- 区域引用有效性检查。
- 管制类型、时段、影响等级、时间范围检查。
- DWD 保留行数统计。

## 4. WSL 执行步骤

同步代码：

```bash
cd ~/projects/hadoop_project

cp -r /mnt/c/Users/lin/Desktop/hadoop_project/data-generator .
cp -r /mnt/c/Users/lin/Desktop/hadoop_project/hive-sql .
cp -r /mnt/c/Users/lin/Desktop/hadoop_project/scripts .
cp -r /mnt/c/Users/lin/Desktop/hadoop_project/docs .
cp /mnt/c/Users/lin/Desktop/hadoop_project/README.md .
```

处理脚本格式：

```bash
dos2unix scripts/hdfs/*.sh scripts/hive/*.sh
chmod +x scripts/hdfs/*.sh scripts/hive/*.sh
```

生成干净数据：

```bash
cd ~/projects/hadoop_project/data-generator

python3 generate_all.py \
  --start-date 2026-05-20 \
  --days 7 \
  --areas 12 \
  --routes 30 \
  --orders-per-day 1000 \
  --controls-per-day 18 \
  --output-dir ../data-samples/raw

python3 validate_generated_data.py --input-dir ../data-samples/raw
```

上传 HDFS 并运行 Hive：

```bash
cd ~/projects/hadoop_project

./scripts/hdfs/upload_raw_data.sh
./scripts/hive/run_all_hive.sh
```

验证空域管制结果：

```bash
hive --hiveconf hive.execution.engine=mr -e "
USE low_altitude_logistics;
SELECT 'ods_airspace_control', COUNT(*) FROM ods_airspace_control;
SELECT 'dwd_airspace_control', COUNT(*) FROM dwd_airspace_control;
SELECT area_id, area_name, dt, control_count, forbidden_count, avg_impact_level, control_pressure_score
FROM dws_airspace_control_day_stats
ORDER BY dt, control_pressure_score DESC
LIMIT 20;
"
```

## 5. 对现有 MVP 链路的影响

当前新增表不会破坏原有前端展示链路：

- 原有 ADS 表结构暂不改变。
- 原有 Spark 主分析暂不改变。
- MySQL、后端、前端暂不需要同步修改。

但 Hive 全链路会多出以下表：

```text
ods_airspace_control
dwd_airspace_control
dws_airspace_control_day_stats
```

## 6. 收口验证结果

当前 `airspace_control` 已成功融入项目执行链路：

```text
data-generator
→ HDFS ODS 路径
→ Hive ODS
→ Hive DWD
→ Hive DWS
→ Hive 质量报告
→ 原有 MVP 链路继续运行
```

验证结论：

| 验证项 | 结果 |
| --- | --- |
| `airspace_control.csv` 生成 | 通过 |
| `validate_generated_data.py` 校验 | 通过 |
| HDFS 分区上传 | 通过 |
| `ods_airspace_control` 可查询 | 通过 |
| `dwd_airspace_control` 可查询 | 通过 |
| `dws_airspace_control_day_stats` 可查询 | 通过 |
| `dwd_data_quality_report` 覆盖空域管制规则 | 通过 |
| 原有 ADS/Spark/MySQL/后端/前端链路 | 未破坏 |

### 6.1 稳定验证口径

新增专门验证 SQL：

```text
hive-sql/99_check_airspace_control.sql
```

新增验证脚本：

```text
scripts/hive/check_airspace_control.sh
```

WSL 中可执行：

```bash
cd ~/projects/hadoop_project

dos2unix scripts/hive/check_airspace_control.sh
chmod +x scripts/hive/check_airspace_control.sh

./scripts/hive/check_airspace_control.sh
```

验证脚本会检查：

1. `ods_airspace_control`、`dwd_airspace_control`、`dws_airspace_control_day_stats` 行数。
2. 每日区域覆盖数、管制总数、限飞/禁飞/临时管制数量。
3. `control_pressure_score` 最高的区域。
4. 空域管制相关数据质量报告规则。

### 6.2 结果解读

如果使用如下参数：

```bash
--days 7 --areas 12 --controls-per-day 18
```

通常预期：

| 表 | 预期 |
| --- | --- |
| `ods_airspace_control` | 约 `7 * 18 = 126` 行 |
| `dwd_airspace_control` | 干净数据下接近 ODS 行数 |
| `dws_airspace_control_day_stats` | 约 `7 * 12 = 84` 行 |

说明：

- DWS 表按“区域 + 日期”聚合，即使某区域当天没有管制，也会保留一行并填充 0。
- 如果使用异常注入，DWD 行数可能少于 ODS，这是正常现象。
- `control_pressure_score` 越高，表示该区域当天空域约束越强，后续可作为 Spark 评分中的负向特征。

## 7. 当前边界

本阶段只完成空域管制数据进入数仓和 DWS 汇总，不直接改变业务评分。

当前没有改动：

- `ads_area_recommendation` 表结构。
- Spark 区域推荐评分。
- MySQL 结果表。
- 后端接口。
- 前端展示。

这样可以保证新增数据主题先稳定落入数仓，再进入后续分析模型。

## 8. 后续增强方向

下一步建议推进：

```text
将 dws_airspace_control_day_stats 纳入 Spark 主分析特征
```

可做的改造：

1. Spark 增加 `dt` 参数。
2. Spark 读取 `dws_airspace_control_day_stats`。
3. 区域推荐评分加入 `control_pressure_score` 或 `airspace_safety_score`。
4. MySQL 增加空域管制结果表。
5. 前端地图展示限飞/禁飞区域和航线影响。
