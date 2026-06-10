# 阶段 9.1 执行记录：深圳市数据真实性增强

## 1. 阶段目标

本阶段目标是在不破坏 MVP 主链路的前提下，提升模拟数据的真实性和城市低空经济场景感。

核心思路：

```text
通用随机城市数据
→ 深圳市重点区域数据
→ 基于经纬度的距离和耗时
→ 为地图可视化和更真实分析做准备
```

## 2. 当前完成内容

已完成 `data-generator/generate_all.py` 的增强：

| 增强点 | 说明 |
| --- | --- |
| 深圳区域配置 | 固定使用深圳重点区域作为分析对象 |
| 近似真实坐标 | 为每个区域配置经纬度 |
| Haversine 距离 | 航线距离由区域坐标计算得到 |
| 地面绕行系数 | 地面配送距离由直线距离乘以绕行系数估算 |
| 业务化耗时 | 地面耗时受拥堵、距离、区域人流影响 |
| 天气影响 | 低空配送耗时和可用性受天气风险影响 |
| Faker 支持 | 可生成更丰富的站点名称 |
| 兼容旧链路 | CSV 表头保持不变，后续 HDFS/Hive/Spark 可继续复用 |

## 3. 深圳区域范围

当前区域包括：

| area_id | 区域 | 行政区 | 类型 |
| --- | --- | --- | --- |
| A001 | Nanshan Science Park | Nanshan | industrial |
| A002 | Shenzhen Bay Headquarters | Nanshan | business |
| A003 | Futian CBD | Futian | business |
| A004 | Huaqiangbei Commercial Area | Futian | business |
| A005 | Luohu Port | Luohu | transport_hub |
| A006 | Shenzhen North Railway Station | Longhua | transport_hub |
| A007 | Baoan International Airport | Baoan | transport_hub |
| A008 | Qianhai Cooperation Zone | Nanshan | business |
| A009 | Longgang Universiade Center | Longgang | residential |
| A010 | Pingshan High-tech Zone | Pingshan | industrial |
| A011 | Yantian Port | Yantian | transport_hub |
| A012 | Guangming Science City | Guangming | campus |
| A013 | Shenzhen People's Hospital | Luohu | hospital |
| A014 | Shenzhen University Town | Nanshan | campus |

说明：坐标用于项目模拟和地图展示准备，属于近似场景坐标，不作为精确地理数据。

## 4. 技术实现

### 4.1 Faker

当前将 Faker 作为可选依赖：

```text
faker==25.9.2
```

用途：

- 生成站点名称中的企业/机构文本。
- 丰富模拟数据的文本真实感。

如果 Faker 未安装，生成器会退回内置站点名，不影响主流程。

### 4.2 Haversine 距离

使用 Haversine 公式计算两个经纬度点之间的球面距离：

```text
flight_distance_km = haversine(start_lng, start_lat, end_lng, end_lat) * 航线修正系数
```

这样无人机航线距离与区域空间关系一致。

### 4.3 地面配送距离

地面配送距离不再随机生成，而是：

```text
ground_distance_km = direct_distance_km * detour_factor
```

其中 `detour_factor` 表示城市道路绕行系数。交通枢纽区域会增加绕行系数。

### 4.4 地面配送耗时

地面配送耗时受以下因素影响：

- 地面配送距离
- 时段拥堵，例如早高峰、晚高峰
- 区域人流密度
- 基础配送速度

### 4.5 低空配送可用性

订单是否可低空配送由以下因素决定：

- 起终点是否存在航线
- 航线是否关闭
- 订单重量是否超过航线最大载重
- 起终点天气风险是否过高
- 航线风险等级是否过高

## 5. 当前生成结果示例

一次默认增强生成结果：

```text
dim_area.csv: 12 rows
uav_route.csv: 30 rows
traffic_flow.csv: 60 rows
weather.csv: 60 rows
delivery_order.csv: 1000 rows
```

校验结果：

```text
Validation passed.
```

## 6. 对后续地图展示的价值

本阶段为地图展示打下基础：

| 数据 | 地图用途 |
| --- | --- |
| `dim_area.center_lng`、`center_lat` | 区域点位 |
| `uav_route.start_area_id`、`end_area_id` | 航线连线 |
| `area_recommend_score` | 区域颜色或热力 |
| `route_stability_score` | 航线颜色或粗细 |
| `weather_risk_level` | 风险区域展示 |

后续前端可以基于这些字段实现：

- 深圳区域点位图
- 低空航线连线图
- 区域推荐热力图
- 航线风险图

## 7. WSL 执行步骤

同步最新代码：

```bash
cd ~/projects/hadoop_project

cp -r /mnt/c/Users/lin/Desktop/hadoop_project/data-generator .
cp -r /mnt/c/Users/lin/Desktop/hadoop_project/docs .
cp /mnt/c/Users/lin/Desktop/hadoop_project/README.md .
```

安装 Faker：

```bash
cd data-generator
pip3 install -r requirements.txt
```

如果网络暂时不可用，也可以先不安装 Faker，生成器会使用内置站点名称。

生成深圳场景数据：

```bash
python3 generate_all.py \
  --start-date 2026-05-20 \
  --days 7 \
  --areas 12 \
  --routes 30 \
  --orders-per-day 1000 \
  --output-dir ../data-samples/raw
```

校验：

```bash
python3 validate_generated_data.py --input-dir ../data-samples/raw
```

查看样例：

```bash
head -n 5 ../data-samples/raw/dim_area.csv
head -n 5 ../data-samples/raw/uav_route.csv
head -n 5 ../data-samples/raw/delivery_order.csv
```

## 8. 对现有链路的影响

本阶段没有修改 CSV 表头，因此理论上后续链路不需要改表结构：

```text
HDFS 上传脚本
Hive ODS/DWD/DWS/ADS
MapReduce
Spark
MySQL
后端
前端
```

但因为数据已经重新生成，如果要让全链路使用新数据，需要重新执行：

```text
HDFS 上传
Hive 数仓
MapReduce
Spark 主分析
MySQL 同步
后端/前端查看
```

## 9. 当前局限

1. 区域坐标为近似模拟坐标，不是精确 GIS 数据。
2. 地面配送距离仍是基于绕行系数估算，不是真实道路导航距离。
3. Faker 目前主要用于站点文本，没有生成完整地址体系。
4. 尚未加入可控异常数据注入。
5. 尚未新增 `airspace_control` 和 `uav_flight_record`。

## 10. 后续建议

下一步建议继续做：

```text
可控异常数据注入 + DWD 数据质量报告
```

这样可以让 Hive 清洗层更有实际价值，也能体现数据治理能力。

