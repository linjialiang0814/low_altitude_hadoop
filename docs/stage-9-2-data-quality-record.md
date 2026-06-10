# 阶段 9.2 执行记录：可控异常注入与 DWD 数据质量报告

## 1. 阶段目标

本阶段目标是在不破坏 MVP 主链路的前提下，引入可控异常数据，让 ODS 到 DWD 的清洗过程更有实际意义，并形成可查询的数据质量报告。

核心思路：

```text
干净深圳模拟数据
→ 按比例注入异常
→ ODS 原样接入
→ DWD 清洗过滤和修正
→ Hive 生成数据质量报告
```

## 2. 是否新增 airspace_control 和 uav_flight_record

本阶段暂不新增 `airspace_control` 和 `uav_flight_record`。

原因：

| 表 | 适合阶段 | 原因 |
| --- | --- | --- |
| `airspace_control` | 下一轮业务增强 | 会影响航线可用性、区域推荐评分、Spark 主分析和前端展示 |
| `uav_flight_record` | 下一轮业务增强 | 会影响航线成功率、延误率、实际飞行耗时和航线稳定性指标 |

本阶段优先聚焦数据治理能力。如果此时同时新增两张业务表，会牵动 ODS、DWD、DWS、ADS、Spark、MySQL、后端和前端，工作边界过大。

建议顺序：

```text
9.2 可控异常注入 + DWD 质量报告
9.3 新增 airspace_control，改造航线可用性和区域评分
9.4 新增 uav_flight_record，改造航线稳定性和效率指标
```

## 3. 当前完成内容

### 3.1 数据生成器增强

已增强 `data-generator/generate_all.py`：

| 参数 | 说明 |
| --- | --- |
| `--anomaly-rate` | 异常注入比例，默认 `0.0`，即不注入 |
| `--anomaly-seed` | 异常注入随机种子，用于保证异常可复现 |

当前支持注入的异常类型：

| 表 | 异常类型 |
| --- | --- |
| `dim_area` | 缺失区域 ID、坐标越界、等级越界 |
| `uav_route` | 缺失航线 ID、非法区域引用、起终点相同、指标越界、非法状态 |
| `traffic_flow` | 缺失交通记录 ID、非法区域引用、车辆数/速度/拥堵指数越界、非法枚举 |
| `weather` | 缺失天气记录 ID、非法区域引用、温度/风速/能见度/降雨/风险等级越界、非法枚举 |
| `delivery_order` | 缺失订单 ID、非法区域引用、重量/优先级/距离/耗时越界、非法枚举、低空可用标识不一致 |

默认情况下不会注入异常，因此不影响原有干净数据生成流程。

### 3.2 校验脚本增强

已增强 `data-generator/validate_generated_data.py`：

| 参数 | 说明 |
| --- | --- |
| `--allow-anomalies` | 允许刻意注入的异常，以 warning 形式输出，不中断验证 |

说明：

- 干净数据：继续使用默认校验。
- 质量治理测试数据：使用 `--allow-anomalies`。

### 3.3 DWD 清洗逻辑增强

已增强 `hive-sql/dwd/02_load_dwd_tables.sql`：

| 表 | 清洗策略 |
| --- | --- |
| `dwd_dim_area` | 过滤空主键、非法区域类型、深圳坐标范围外数据，修正等级范围 |
| `dwd_uav_route` | 校验起终点区域存在、起终点不同、距离/耗时/成功率/风险/载重/状态合法 |
| `dwd_traffic_flow` | 校验区域存在、过滤非法枚举，修正速度和拥堵指数范围 |
| `dwd_delivery_order` | 校验起终点区域存在、过滤非法枚举，修正数值范围，修正低空可用标识不一致 |
| `dwd_weather` | 校验区域存在、过滤非法枚举，修正风速/能见度/降雨/风险等级范围 |

### 3.4 数据质量报告 SQL

新增 `hive-sql/dwd/03_quality_report.sql`，生成 Hive 表：

```text
dwd_data_quality_report
```

字段：

| 字段 | 说明 |
| --- | --- |
| `layer_name` | 检查层级，例如 ODS、DWD |
| `table_name` | 被检查表 |
| `dt` | 分区日期；维度表使用 `__all__` |
| `rule_code` | 质量规则编码 |
| `rule_desc` | 质量规则说明 |
| `total_count` | 检查总行数 |
| `abnormal_count` | 异常行数 |
| `abnormal_rate` | 异常比例 |
| `severity` | 严重程度 |
| `report_time` | 报告生成时间 |

已接入 `scripts/hive/run_all_hive.sh`，执行 Hive 全链路时会自动生成质量报告。

## 4. WSL 执行步骤

同步本阶段代码：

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
dos2unix scripts/hive/*.sh scripts/hdfs/*.sh
chmod +x scripts/hive/*.sh scripts/hdfs/*.sh
```

生成带少量异常的深圳模拟数据：

```bash
cd ~/projects/hadoop_project/data-generator

python3 generate_all.py \
  --start-date 2026-05-20 \
  --days 7 \
  --areas 12 \
  --routes 30 \
  --orders-per-day 1000 \
  --anomaly-rate 0.02 \
  --output-dir ../data-samples/raw
```

校验结构并允许异常：

```bash
python3 validate_generated_data.py --input-dir ../data-samples/raw --allow-anomalies
```

上传并运行 Hive：

```bash
cd ~/projects/hadoop_project

./scripts/hdfs/upload_raw_data.sh
./scripts/hive/run_all_hive.sh
```

单独查看质量报告：

```bash
hive --hiveconf hive.execution.engine=mr -e "
USE low_altitude_logistics;
SELECT table_name, dt, rule_code, abnormal_count, abnormal_rate, severity
FROM dwd_data_quality_report
WHERE abnormal_count > 0
ORDER BY abnormal_rate DESC, abnormal_count DESC
LIMIT 30;
"
```

## 5. 预期结果

使用 `--anomaly-rate 0.02` 后，预期现象是：

1. 生成器会输出每张表的异常注入摘要。
2. 校验脚本在 `--allow-anomalies` 模式下通过，并打印部分异常样例。
3. Hive ODS 表保留异常数据。
4. DWD 表过滤或修正部分异常数据。
5. `dwd_data_quality_report` 中能看到异常规则、异常数量和异常比例。
6. 后续 DWS、ADS、Spark、MySQL 仍基于清洗后的 DWD 数据继续运行。

## 6. 实际验证结果

已使用 `--anomaly-rate 0.02` 成功跑完整条 MVP 链路：

```text
数据生成
→ HDFS 上传
→ Hive ODS/DWD/DWS/ADS
→ MapReduce
→ Spark
→ MySQL 同步
→ 后端接口
→ 前端展示
```

验证结论：

| 验证点 | 结果 |
| --- | --- |
| ODS 接入异常数据 | 通过 |
| DWD 清洗和修正 | 通过 |
| DWD 数据质量报告 | 通过 |
| 下游 DWS/ADS 继续运行 | 通过 |
| Spark 主分析继续运行 | 通过 |
| MySQL、后端、前端展示 | 通过 |

这说明当前链路已经具备基础抗脏数据能力。后续的数据质量增强可以围绕重复主键、时间格式、分区一致性、质量报告可视化继续扩展。

## 7. 当前局限

1. 异常规则仍是规则驱动，没有引入 Great Expectations、Deequ 等专门数据质量框架。
2. 质量报告目前写在 Hive 表中，尚未同步到 MySQL 或前端展示。
3. 暂未做重复主键检测。
4. 暂未对时间格式进行严格正则校验。
5. 暂未新增 `airspace_control` 和 `uav_flight_record`。

## 8. 后续增强方向

建议下一步推进：

```text
新增 airspace_control，并改造低空航线可用性、区域推荐评分和地图展示基础数据
```

之后再推进：

```text
新增 uav_flight_record，用真实飞行记录替代 uav_route 中的静态成功率和平均耗时
```
