# 数据生成模块

本目录用于存放 Python 数据模拟程序。

当前版本生成深圳市低空物流场景下的数据分析 CSV：

- `dim_area.csv`：区域基础数据
- `traffic_flow.csv`：地面交通流数据
- `delivery_order.csv`：配送订单数据
- `uav_route.csv`：无人机航线数据
- `weather.csv`：气象数据
- `airspace_control.csv`：空域管制数据
- `uav_flight_record.csv`：无人机实际飞行记录

## 运行方式

在项目根目录执行：

```bash
cd data-generator
python3 generate_all.py
```

默认输出目录：

```text
data-samples/raw/
```

也可以指定参数：

```bash
python3 generate_all.py \
  --start-date 2026-05-20 \
  --days 7 \
  --areas 10 \
  --routes 24 \
  --orders-per-day 1000 \
  --controls-per-day 18 \
  --anomaly-rate 0.02 \
  --output-dir ../data-samples/raw
```

## 参数说明

| 参数 | 默认值 | 说明 |
| --- | --- | --- |
| `--start-date` | `2026-05-20` | 起始日期 |
| `--days` | `1` | 生成天数 |
| `--areas` | `12` | 区域数量 |
| `--routes` | `30` | 无人机航线数量 |
| `--orders-per-day` | `1000` | 每天订单数 |
| `--controls-per-day` | `18` | 每天空域管制记录数 |
| `--seed` | `20260520` | 随机种子 |
| `--anomaly-rate` | `0.0` | 可控异常数据注入比例，默认不注入 |
| `--anomaly-seed` | `20260521` | 异常注入随机种子 |
| `--output-dir` | `../data-samples/raw` | 输出目录 |

## 当前增强点

当前版本已经从通用随机城市升级为深圳市低空物流模拟场景：

- 区域固定为深圳重点区域，例如南山科技园、福田中心区、宝安机场、前海合作区、盐田港、光明科学城。
- 区域包含近似真实经纬度，为后续地图展示和航线连线做准备。
- 无人机航线距离基于 Haversine 公式计算，不再完全随机。
- 地面配送距离基于低空直线距离和地面绕行系数估算。
- 地面配送耗时受距离、时段拥堵和区域人流影响。
- 低空配送耗时受航线距离、天气风险和载重影响。
- Faker 可用于生成更丰富的站点名称；如果未安装 Faker，会自动退回内置站点名称。
- 支持通过 `--anomaly-rate` 显式注入缺失主键、非法引用、越界数值、非法枚举和低空配送标识不一致等脏数据。
- 新增空域管制数据，用于描述深圳重点区域在不同时段的限飞、禁飞和临时管制状态。
- 新增无人机实际飞行记录，用于按日聚合航线真实成功率和实际飞行耗时。

安装依赖：

```bash
pip3 install -r requirements.txt
```

## 数据校验

生成数据后可以执行：

```bash
python3 validate_generated_data.py --input-dir ../data-samples/raw
```

如果生成时使用了 `--anomaly-rate`，校验时应允许这些刻意注入的异常：

```bash
python3 validate_generated_data.py --input-dir ../data-samples/raw --allow-anomalies
```

校验内容包括：

- 必需 CSV 文件是否存在
- 表头是否与数据字典一致
- 订单、交通、天气、航线中的区域引用是否有效
- 可低空配送订单是否存在有效航线
- 飞行记录是否关联有效订单和航线

说明：`--allow-anomalies` 只适合质量治理测试数据。干净数据仍建议使用默认校验模式。
