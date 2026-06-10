# 指标设计文档

## 1. 设计目标

本文档定义智慧交通与低空物流协同分析平台第一阶段需要计算的核心指标，包括指标含义、计算口径、依赖数据和输出位置。

指标设计服务于三个目标：

1. 衡量地面交通压力。
2. 衡量低空物流运行效率。
3. 判断区域是否适合优先发展低空物流。

## 2. 指标分层

| 指标层级 | 说明 | 示例 |
| --- | --- | --- |
| 基础指标 | 从单表直接聚合得到 | 订单量、平均速度、平均风速 |
| 衍生指标 | 由多个基础指标计算得到 | 配送节省时间、天气安全得分 |
| 综合指标 | 面向业务决策的评分或等级 | 区域推荐评分、起降点建设优先级 |

## 3. 核心指标总览

| 指标 | 类型 | MVP 必需 | 输出表建议 |
| --- | --- | --- | --- |
| 区域订单量 | 基础指标 | 是 | `dws_area_day_stats` |
| 区域平均拥堵指数 | 基础指标 | 是 | `dws_area_day_stats` |
| 区域平均车速 | 基础指标 | 是 | `dws_area_day_stats` |
| 低空可配送订单数 | 基础指标 | 是 | `dws_area_day_stats` |
| 低空可配送订单占比 | 衍生指标 | 是 | `ads_area_recommendation` |
| 地面平均配送耗时 | 基础指标 | 是 | `ads_delivery_mode_compare` |
| 低空平均配送耗时 | 基础指标 | 是 | `ads_delivery_mode_compare` |
| 平均节省时间 | 衍生指标 | 是 | `ads_delivery_mode_compare` |
| 航线平均飞行耗时 | 基础指标 | 是 | `dws_route_day_stats` |
| 航线成功率 | 基础指标 | 是 | `dws_route_day_stats` |
| 天气安全得分 | 衍生指标 | 是 | `ads_area_recommendation` |
| 航线稳定性得分 | 衍生指标 | 是 | `ads_area_recommendation` |
| 区域推荐评分 | 综合指标 | 是 | `ads_area_recommendation` |
| 区域推荐等级 | 综合指标 | 是 | `ads_area_recommendation` |

## 4. 地面交通指标

### 4.1 区域订单量

业务含义：衡量区域配送需求强度。

计算口径：

```text
区域订单量 = 统计周期内 start_area_id 或 end_area_id 等于该区域的订单数
```

MVP 中建议先按起点区域统计：

```text
area_order_count = count(order_id) group by start_area_id, dt
```

依赖数据：

```text
delivery_order
```

输出层：

```text
DWS / ADS
```

### 4.2 区域平均拥堵指数

业务含义：衡量区域地面交通拥堵程度。

计算口径：

```text
avg_congestion_index = avg(congestion_index)
```

依赖数据：

```text
traffic_flow
```

输出层：

```text
DWS / ADS
```

### 4.3 区域平均车速

业务含义：辅助判断区域交通运行效率。

计算口径：

```text
avg_speed = avg(avg_speed)
```

依赖数据：

```text
traffic_flow
```

输出层：

```text
DWS
```

### 4.4 交通压力得分

业务含义：将拥堵指数转换成 0-100 的评分，值越高表示越需要低空物流缓解。

建议公式：

```text
traffic_pressure_score = min(avg_congestion_index / 10 * 100, 100)
```

说明：

```text
拥堵指数范围为 0-10，直接线性映射到 0-100。
```

输出层：

```text
ADS
```

## 5. 低空物流指标

### 5.1 低空可配送订单数

业务含义：衡量区域内适合无人机配送的订单规模。

计算口径：

```text
uav_available_order_count = count(order_id where uav_available = 1)
```

依赖数据：

```text
delivery_order
```

输出层：

```text
DWS / ADS
```

### 5.2 低空可配送订单占比

业务含义：衡量低空物流在区域订单中的适配范围。

计算口径：

```text
uav_available_ratio = uav_available_order_count / area_order_count
```

异常处理：

```text
如果 area_order_count = 0，则 uav_available_ratio = 0。
```

输出层：

```text
ADS
```

### 5.3 地面平均配送耗时

业务含义：衡量传统地面配送效率。

计算口径：

```text
avg_ground_time = avg(ground_estimated_time_min)
```

依赖数据：

```text
delivery_order
```

输出层：

```text
ADS
```

### 5.4 低空平均配送耗时

业务含义：衡量无人机配送效率。

计算口径：

```text
avg_uav_time = avg(uav_estimated_time_min where uav_available = 1)
```

输出层：

```text
ADS
```

### 5.5 平均节省时间

业务含义：衡量低空物流相对地面配送的效率提升。

计算口径：

```text
avg_saved_time = avg_ground_time - avg_uav_time
```

输出层：

```text
ADS
```

### 5.6 低空配送效率得分

业务含义：将节省时间转换为 0-100 分。

建议公式：

```text
uav_efficiency_score = min(max(avg_saved_time, 0) / 30 * 100, 100)
```

说明：

```text
默认认为平均节省 30 分钟或以上可以获得满分。
```

输出层：

```text
ADS
```

## 6. 航线指标

### 6.1 航线平均飞行耗时

业务含义：衡量航线运行效率。

计算口径：

```text
route_avg_flight_time = avg(success flight actual_flight_time_min)
```

阶段 9.7 起优先使用 `uav_flight_record.actual_flight_time_min` 聚合。没有飞行记录时回退到 `uav_route.avg_flight_time_min`。

输出层：

```text
DWS / ADS
```

### 6.2 航线成功率

业务含义：衡量航线稳定性。

计算口径：

MVP：

```text
route_success_rate = uav_route.success_rate
```

阶段 9.7 动态口径：

```text
route_success_rate = count(success flight) / count(all flight)
```

没有飞行记录时回退到 `uav_route.success_rate`。

输出层：

```text
DWS / ADS
```

### 6.3 航线稳定性得分

业务含义：将航线成功率和风险等级合成为 0-100 分。

建议公式：

```text
route_stability_score =
  success_rate * 70
  + (1 - (risk_level - 1) / 4) * 30
```

### 6.4 航线综合推荐评分

阶段 9.8 起，Spark 在稳定性之外增加飞行效率、航线活跃度和数据置信度，形成更完整的航线推荐评分：

```text
route_recommend_score =
  success_score * 0.35
  + risk_safety_score * 0.20
  + time_efficiency_score * 0.20
  + flight_activity_score * 0.10
  + data_confidence_score * 0.15
```

区域推荐中的航线特征使用起点区域下航线综合推荐评分的平均值。

说明：

```text
success_rate 范围 0-1。
risk_level 范围 1-5，1 风险最低，5 风险最高。
```

输出层：

```text
ADS
```

## 7. 天气指标

### 7.1 天气风险等级

业务含义：衡量天气对无人机飞行的影响。

MVP 中由数据生成器直接生成 `weather_risk_level`，范围 1-5。

增强阶段可基于风速、降雨、能见度计算：

```text
weather_risk_level =
  wind_speed_mps 风险
  + rainfall_mm 风险
  + visibility_km 风险
```

### 7.2 天气安全得分

业务含义：将天气风险转换为 0-100 分，值越高越适合飞行。

建议公式：

```text
weather_safety_score = (1 - (avg_weather_risk_level - 1) / 4) * 100
```

说明：

```text
天气风险等级 1 对应 100 分。
天气风险等级 5 对应 0 分。
```

输出层：

```text
ADS
```

## 8. 区域综合推荐指标

### 8.1 区域推荐评分

业务含义：综合判断区域是否适合优先发展低空物流。

MVP 推荐公式：

```text
area_recommend_score =
  traffic_pressure_score * 0.35
  + uav_efficiency_score * 0.30
  + weather_safety_score * 0.20
  + route_stability_score * 0.15
```

权重解释：

| 分项 | 权重 | 说明 |
| --- | --- | --- |
| 交通压力得分 | 0.35 | 地面越拥堵，越需要低空物流 |
| 低空配送效率得分 | 0.30 | 节省时间越多，价值越高 |
| 天气安全得分 | 0.20 | 天气越安全，运行越可靠 |
| 航线稳定性得分 | 0.15 | 航线越稳定，越适合常态化运行 |

### 8.2 区域推荐等级

业务含义：将评分转为前端展示和业务解释更友好的等级。

建议规则：

| 分数范围 | 等级 | 说明 |
| --- | --- | --- |
| `score >= 80` | `A` | 高度推荐 |
| `60 <= score < 80` | `B` | 推荐 |
| `40 <= score < 60` | `C` | 谨慎推荐 |
| `score < 40` | `D` | 暂不推荐 |

输出表：

```text
ads_area_recommendation
```

## 9. 推荐 ADS 表设计

### 9.1 ads_area_recommendation

用于展示区域低空物流推荐结果。

| 字段 | 说明 |
| --- | --- |
| `dt` | 日期 |
| `area_id` | 区域 ID |
| `area_name` | 区域名称 |
| `area_type` | 区域类型 |
| `order_count` | 订单量 |
| `uav_available_order_count` | 低空可配送订单数 |
| `avg_congestion_index` | 平均拥堵指数 |
| `avg_saved_time_min` | 平均节省时间 |
| `traffic_pressure_score` | 交通压力得分 |
| `uav_efficiency_score` | 低空配送效率得分 |
| `weather_safety_score` | 天气安全得分 |
| `route_stability_score` | 航线稳定性得分 |
| `success_score` | 成功率得分 |
| `risk_safety_score` | 风险安全得分 |
| `time_efficiency_score` | 飞行效率得分 |
| `flight_activity_score` | 航线活跃度得分 |
| `data_confidence_score` | 数据置信度得分 |
| `route_recommend_score` | 航线综合推荐评分 |
| `route_recommend_level` | 航线推荐等级 |
| `area_recommend_score` | 区域推荐评分 |
| `recommend_level` | 推荐等级 |

### 9.2 ads_delivery_mode_compare

用于展示地面配送和低空配送效率对比。

| 字段 | 说明 |
| --- | --- |
| `dt` | 日期 |
| `area_id` | 区域 ID |
| `area_name` | 区域名称 |
| `avg_ground_time_min` | 地面平均配送耗时 |
| `avg_uav_time_min` | 低空平均配送耗时 |
| `avg_saved_time_min` | 平均节省时间 |
| `uav_available_ratio` | 低空可配送订单占比 |

### 9.3 ads_route_efficiency_rank

用于展示航线效率排行。

| 字段 | 说明 |
| --- | --- |
| `route_id` | 航线 ID |
| `start_area_name` | 起点区域 |
| `end_area_name` | 终点区域 |
| `flight_distance_km` | 飞行距离 |
| `avg_flight_time_min` | 平均飞行耗时 |
| `success_rate` | 成功率 |
| `risk_level` | 风险等级 |
| `flight_count` | 实际飞行次数 |
| `successful_flight_count` | 成功飞行次数 |
| `failed_flight_count` | 失败飞行次数 |
| `metric_source` | 动态飞行记录或静态回退标识 |
| `route_stability_score` | 航线稳定性得分 |

## 10. MVP 指标验收标准

MVP 阶段至少要产出以下结果：

```text
1. 每个区域每日订单量
2. 每个区域每日平均拥堵指数
3. 每个区域每日低空可配送订单占比
4. 每个区域地面配送与低空配送平均耗时
5. 每个区域平均节省时间
6. 每个区域推荐评分和推荐等级
7. 航线效率排行
```

这些指标应能从 Hive ADS 层查询，并最终同步到 MySQL 供后端接口使用。
