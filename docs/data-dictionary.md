# 数据字典

## 1. 设计目标

本文档定义智慧交通与低空物流协同分析平台第一阶段使用的数据主题、字段结构、字段含义和关联关系。数据字典是后续数据生成、Hive 建表、Spark 计算、MySQL 结果表和前端展示的共同依据。

第一版数据采用 CSV 文件生成和接入。字段命名统一使用小写字母和下划线。

## 2. 数据主题总览

| 数据主题 | 表/文件名 | 类型 | 是否 MVP 必需 | 说明 |
| --- | --- | --- | --- | --- |
| 区域基础数据 | `dim_area` | 维度表 | 是 | 城市区域、经纬度、功能类型 |
| 道路基础数据 | `dim_road` | 维度表 | 可选 | 区域内道路信息，MVP 可简化 |
| 地面交通流数据 | `traffic_flow` | 事实表 | 是 | 区域或道路粒度的交通状态 |
| 配送订单数据 | `delivery_order` | 事实表 | 是 | 地面配送与低空配送对比基础 |
| 无人机航线数据 | `uav_route` | 维度/事实表 | 是 | 起降区域、航线距离、风险等级 |
| 无人机飞行记录 | `uav_flight_record` | 事实表 | 增强已接入 | 航线每日真实飞行状态和耗时 |
| 气象数据 | `weather` | 事实表 | 是 | 区域时段天气条件 |
| 空域管制数据 | `airspace_control` | 事实表 | 增强已接入 | 禁飞、限飞、临时管制信息 |

## 3. 公共字段约定

| 字段 | 类型 | 说明 | 示例 |
| --- | --- | --- | --- |
| `dt` | string | 数据分区日期，格式 `yyyy-MM-dd` | `2026-05-20` |
| `record_time` | string | 记录时间，格式 `yyyy-MM-dd HH:mm:ss` | `2026-05-20 08:30:00` |
| `area_id` | string | 区域 ID | `A001` |
| `route_id` | string | 无人机航线 ID | `R001` |
| `order_id` | string | 配送订单 ID | `O202605200001` |

金额、距离、时间类字段在 CSV 中先使用普通数值，Hive 中再映射为合适类型。

## 4. 区域基础表 dim_area

### 4.1 业务含义

描述城市分析区域，是交通数据、订单数据、天气数据、航线数据的基础关联维度。

### 4.2 字段定义

| 字段 | 类型 | 是否必填 | 说明 | 示例 |
| --- | --- | --- | --- | --- |
| `area_id` | string | 是 | 区域 ID | `A001` |
| `area_name` | string | 是 | 区域名称 | `滨江商务区` |
| `district_name` | string | 是 | 行政区名称 | `滨江区` |
| `area_type` | string | 是 | 区域类型 | `business` |
| `center_lng` | double | 是 | 区域中心经度 | `120.2156` |
| `center_lat` | double | 是 | 区域中心纬度 | `30.2113` |
| `population_level` | int | 是 | 人流密度等级，1-5 | `4` |
| `logistics_demand_level` | int | 是 | 物流需求等级，1-5 | `5` |

### 4.3 枚举说明

`area_type`：

| 值 | 说明 |
| --- | --- |
| `business` | 商务区 |
| `residential` | 居住区 |
| `industrial` | 产业园区 |
| `hospital` | 医院/应急区域 |
| `campus` | 校园区域 |
| `transport_hub` | 交通枢纽 |

## 5. 道路基础表 dim_road

### 5.1 业务含义

描述区域内道路基础信息。MVP 可以不强依赖该表，交通流数据可直接按 `area_id` 聚合。

### 5.2 字段定义

| 字段 | 类型 | 是否必填 | 说明 | 示例 |
| --- | --- | --- | --- | --- |
| `road_id` | string | 是 | 道路 ID | `RD001` |
| `road_name` | string | 是 | 道路名称 | `江南大道` |
| `area_id` | string | 是 | 所属区域 ID | `A001` |
| `road_level` | string | 是 | 道路等级 | `main` |
| `length_km` | double | 是 | 道路长度，单位 km | `3.2` |
| `lane_count` | int | 是 | 车道数 | `4` |

### 5.3 枚举说明

`road_level`：

| 值 | 说明 |
| --- | --- |
| `express` | 快速路 |
| `main` | 主干道 |
| `secondary` | 次干道 |
| `branch` | 支路 |

## 6. 地面交通流表 traffic_flow

### 6.1 业务含义

描述不同区域或道路在不同时间片的地面交通状态，用于计算交通压力和低空物流适配度。

### 6.2 字段定义

| 字段 | 类型 | 是否必填 | 说明 | 示例 |
| --- | --- | --- | --- | --- |
| `traffic_id` | string | 是 | 交通记录 ID | `TF202605200001` |
| `area_id` | string | 是 | 区域 ID | `A001` |
| `road_id` | string | 否 | 道路 ID | `RD001` |
| `record_time` | string | 是 | 记录时间 | `2026-05-20 08:30:00` |
| `time_slot` | string | 是 | 时段类型 | `morning_peak` |
| `vehicle_count` | int | 是 | 车辆数量 | `128` |
| `avg_speed` | double | 是 | 平均速度，km/h | `23.5` |
| `congestion_index` | double | 是 | 拥堵指数，0-10 | `7.8` |
| `event_type` | string | 是 | 交通事件类型 | `none` |
| `dt` | string | 是 | 分区日期 | `2026-05-20` |

### 6.3 枚举说明

`time_slot`：

| 值 | 说明 |
| --- | --- |
| `early_morning` | 凌晨 |
| `morning_peak` | 早高峰 |
| `daytime` | 日间平峰 |
| `evening_peak` | 晚高峰 |
| `night` | 夜间 |

`event_type`：

| 值 | 说明 |
| --- | --- |
| `none` | 无事件 |
| `accident` | 事故 |
| `construction` | 施工 |
| `control` | 交通管制 |
| `weather` | 天气影响 |

## 7. 配送订单表 delivery_order

### 7.1 业务含义

描述城市配送订单，用于判断订单是否适合低空配送，以及对比地面配送和无人机配送效率。

### 7.2 字段定义

| 字段 | 类型 | 是否必填 | 说明 | 示例 |
| --- | --- | --- | --- | --- |
| `order_id` | string | 是 | 订单 ID | `O202605200001` |
| `start_area_id` | string | 是 | 起点区域 ID | `A001` |
| `end_area_id` | string | 是 | 终点区域 ID | `A003` |
| `route_id` | string | 否 | 匹配的无人机航线 ID | `R002` |
| `order_time` | string | 是 | 下单时间 | `2026-05-20 09:10:00` |
| `time_slot` | string | 是 | 时段类型 | `morning_peak` |
| `goods_type` | string | 是 | 货物类型 | `medicine` |
| `weight_kg` | double | 是 | 重量，kg | `2.4` |
| `priority_level` | int | 是 | 优先级，1-5 | `5` |
| `ground_distance_km` | double | 是 | 地面配送距离，km | `8.6` |
| `ground_estimated_time_min` | double | 是 | 地面预计耗时，分钟 | `42.0` |
| `uav_estimated_time_min` | double | 否 | 低空预计耗时，分钟 | `16.0` |
| `uav_available` | int | 是 | 是否适合无人机配送，1 是，0 否 | `1` |
| `order_status` | string | 是 | 订单状态 | `completed` |
| `dt` | string | 是 | 分区日期 | `2026-05-20` |

### 7.3 枚举说明

`goods_type`：

| 值 | 说明 |
| --- | --- |
| `medicine` | 药品/医疗物资 |
| `fresh_food` | 生鲜 |
| `document` | 文件 |
| `consumer_goods` | 普通消费品 |
| `emergency` | 应急物资 |

`order_status`：

| 值 | 说明 |
| --- | --- |
| `created` | 已创建 |
| `assigned` | 已分配 |
| `completed` | 已完成 |
| `cancelled` | 已取消 |

## 8. 无人机航线表 uav_route

### 8.1 业务含义

描述低空物流航线的基础属性和历史稳定性，用于匹配订单、计算航线效率和区域推荐评分。

### 8.2 字段定义

| 字段 | 类型 | 是否必填 | 说明 | 示例 |
| --- | --- | --- | --- | --- |
| `route_id` | string | 是 | 航线 ID | `R001` |
| `start_area_id` | string | 是 | 起飞区域 ID | `A001` |
| `end_area_id` | string | 是 | 降落区域 ID | `A003` |
| `start_point_name` | string | 是 | 起飞点名称 | `滨江站点` |
| `end_point_name` | string | 是 | 降落点名称 | `医院站点` |
| `flight_distance_km` | double | 是 | 飞行距离，km | `5.1` |
| `avg_flight_time_min` | double | 是 | 平均飞行耗时，分钟 | `14.5` |
| `success_rate` | double | 是 | 成功率，0-1 | `0.96` |
| `risk_level` | int | 是 | 风险等级，1-5 | `2` |
| `max_payload_kg` | double | 是 | 最大载重，kg | `5.0` |
| `route_status` | string | 是 | 航线状态 | `active` |

### 8.3 枚举说明

`route_status`：

| 值 | 说明 |
| --- | --- |
| `active` | 可用 |
| `limited` | 限制运行 |
| `closed` | 关闭 |

## 9. 无人机飞行记录表 uav_flight_record

### 9.1 业务含义

描述已经实际执行的无人机飞行任务。它与静态航线维表 `uav_route` 不同：静态航线表描述规划属性，飞行记录表描述每日真实运行表现，用于动态计算航线成功率和实际平均耗时。

### 9.2 字段定义

| 字段 | 类型 | 是否必填 | 说明 | 示例 |
| --- | --- | --- | --- | --- |
| `flight_id` | string | 是 | 飞行记录 ID | `F202605200001` |
| `order_id` | string | 是 | 关联配送订单 ID | `O202605200001` |
| `route_id` | string | 是 | 航线 ID | `R001` |
| `departure_time` | string | 是 | 实际起飞时间 | `2026-05-20 10:00:00` |
| `arrival_time` | string | 否 | 实际抵达时间，失败飞行可为空 | `2026-05-20 10:16:00` |
| `time_slot` | string | 是 | 所属时段 | `daytime` |
| `actual_flight_time_min` | double | 是 | 实际飞行耗时，分钟 | `16.0` |
| `payload_kg` | double | 是 | 实际载重，kg | `2.8` |
| `flight_status` | string | 是 | 飞行状态 | `success` |
| `failure_reason` | string | 否 | 失败原因，成功飞行为空 | `weather` |
| `dt` | string | 是 | 分区日期 | `2026-05-20` |

## 10. 气象数据表 weather

### 10.1 业务含义

描述区域粒度的天气情况，用于判断无人机配送安全性。

### 10.2 字段定义

| 字段 | 类型 | 是否必填 | 说明 | 示例 |
| --- | --- | --- | --- | --- |
| `weather_id` | string | 是 | 气象记录 ID | `W202605200001` |
| `area_id` | string | 是 | 区域 ID | `A001` |
| `record_time` | string | 是 | 记录时间 | `2026-05-20 09:00:00` |
| `time_slot` | string | 是 | 时段类型 | `morning_peak` |
| `temperature_c` | double | 是 | 温度，摄氏度 | `26.5` |
| `wind_speed_mps` | double | 是 | 风速，m/s | `4.2` |
| `visibility_km` | double | 是 | 能见度，km | `8.0` |
| `rainfall_mm` | double | 是 | 降雨量，mm | `0.0` |
| `weather_type` | string | 是 | 天气类型 | `clear` |
| `weather_risk_level` | int | 是 | 天气风险等级，1-5 | `1` |
| `dt` | string | 是 | 分区日期 | `2026-05-20` |

### 10.3 枚举说明

`weather_type`：

| 值 | 说明 |
| --- | --- |
| `clear` | 晴 |
| `cloudy` | 多云 |
| `rain` | 雨 |
| `fog` | 雾 |
| `wind` | 大风 |
| `storm` | 强对流 |

## 11. 空域管制表 airspace_control

### 11.1 业务含义

描述区域内低空飞行管制情况，用于判断航线可用性、区域推荐评分和后续地图展示。当前增强阶段已接入数据生成、HDFS、Hive ODS/DWD/DWS。

### 11.2 字段定义

| 字段 | 类型 | 是否必填 | 说明 | 示例 |
| --- | --- | --- | --- | --- |
| `control_id` | string | 是 | 管制记录 ID | `C202605200001` |
| `area_id` | string | 是 | 区域 ID | `A001` |
| `control_type` | string | 是 | 管制类型 | `limited` |
| `start_time` | string | 是 | 开始时间 | `2026-05-20 08:00:00` |
| `end_time` | string | 是 | 结束时间 | `2026-05-20 12:00:00` |
| `time_slot` | string | 是 | 管制所属时段 | `morning_peak` |
| `impact_level` | int | 是 | 影响等级，1-5 | `3` |
| `description` | string | 否 | 管制说明 | `临时活动限飞` |
| `dt` | string | 是 | 分区日期 | `2026-05-20` |

### 11.3 枚举说明

`control_type`：

| 值 | 说明 |
| --- | --- |
| `none` | 无管制 |
| `limited` | 限飞 |
| `forbidden` | 禁飞 |
| `temporary` | 临时管制 |

## 12. 表关联关系

核心关联关系如下：

| 左表 | 字段 | 右表 | 字段 | 说明 |
| --- | --- | --- | --- | --- |
| `traffic_flow` | `area_id` | `dim_area` | `area_id` | 交通状态关联区域 |
| `weather` | `area_id` | `dim_area` | `area_id` | 天气状态关联区域 |
| `delivery_order` | `start_area_id` | `dim_area` | `area_id` | 订单起点区域 |
| `delivery_order` | `end_area_id` | `dim_area` | `area_id` | 订单终点区域 |
| `delivery_order` | `route_id` | `uav_route` | `route_id` | 订单匹配航线 |
| `uav_flight_record` | `order_id` | `delivery_order` | `order_id` | 飞行记录关联配送订单 |
| `uav_flight_record` | `route_id` | `uav_route` | `route_id` | 飞行记录关联航线 |
| `uav_route` | `start_area_id` | `dim_area` | `area_id` | 航线起点区域 |
| `uav_route` | `end_area_id` | `dim_area` | `area_id` | 航线终点区域 |
| `airspace_control` | `area_id` | `dim_area` | `area_id` | 管制区域 |

## 13. MVP 数据范围

MVP 阶段优先生成并使用以下 5 张表：

```text
dim_area
traffic_flow
delivery_order
uav_route
weather
```

可选增强表：

```text
dim_road
```

建议 MVP 初始数据规模：

| 数据 | 规模 |
| --- | --- |
| 区域 | 8-12 个 |
| 航线 | 15-30 条 |
| 交通记录 | 每天 5 个时段 x 区域数 |
| 订单 | 每天 500-2000 条 |
| 天气记录 | 每天 5 个时段 x 区域数 |
| 飞行记录 | 按已完成且可低空配送订单生成 |
