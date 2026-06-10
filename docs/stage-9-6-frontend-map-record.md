# 阶段 9.6 执行记录：前端地图、起降点连线与热力视图

## 1. 阶段目标

本阶段目标是在已有 MVP 前端图表基础上，补充面向深圳低空物流场景的空间化展示能力，让区域推荐结果不只停留在表格和柱状图中，而是可以通过“区域起降点、航线连线、推荐热度”进行直观观察。

本阶段仍保持轻量实现，不引入外部地图 SDK。当前采用 ECharts 的二维坐标系，以经纬度作为坐标轴展示深圳区域节点和低空航线；后续如果需要更真实的地图底图，可以再接入高德地图、百度地图、Mapbox 或 ECharts 地图扩展。

## 2. 本次完成内容

### 2.1 MySQL 结果表扩展

新增两张面向地图展示的 MySQL 表：

| 表名 | 来源 Hive 表 | 用途 |
| --- | --- | --- |
| `map_area_node` | `dwd_dim_area` | 保存区域起降点、经纬度、区域类型和需求等级 |
| `map_route_edge` | `dwd_uav_route` | 保存低空航线起终点、飞行距离、平均耗时、成功率和风险等级 |

对应修改：

- `scripts/mysql/init_result_tables.sql`
- `spark-jobs/sync_ads_to_mysql.py`
- `scripts/mysql/check_result_tables.sh`

### 2.2 后端接口扩展

新增两个地图接口：

| 接口 | 说明 |
| --- | --- |
| `GET /api/map/areas?mode=daily&dt=2026-05-20` | 查询按日口径区域地图节点和推荐热度 |
| `GET /api/map/areas?mode=overall` | 查询多日总体口径区域地图节点和推荐热度 |
| `GET /api/map/routes` | 查询低空航线连线数据 |

对应修改：

- `backend/src/main/java/com/lowaltitude/backend/controller/AnalysisController.java`
- `backend/src/main/java/com/lowaltitude/backend/service/AnalysisService.java`

### 2.3 前端空间视图

新增“深圳低空物流空间视图”面板：

- 使用区域经纬度绘制起降点。
- 使用航线起终点绘制低空航线连线。
- 使用推荐分作为热度颜色。
- 使用订单量和推荐分共同影响节点大小。
- 支持“按日 / 总体”两种地图口径切换。
- 保留原有 KPI、区域推荐、配送方式对比、航线排行、交通压力等图表。

对应修改：

- `frontend/src/api.js`
- `frontend/src/charts.js`
- `frontend/src/App.vue`
- `frontend/src/styles.css`

## 3. 当前技术实现

| 层次 | 技术 | 本阶段作用 |
| --- | --- | --- |
| Hive | `dwd_dim_area`、`dwd_uav_route` | 提供地图节点和航线基础数据 |
| Spark | PySpark JDBC 写入 | 将 Hive 维度数据同步到 MySQL |
| MySQL | `map_area_node`、`map_route_edge` | 支撑后端地图接口查询 |
| Spring Boot | REST API | 聚合地图节点、航线和推荐结果 |
| Vue | 单页前端 | 管理日期、地图口径和页面状态 |
| ECharts | `lines`、`effectScatter` | 绘制航线连线、起降点和热度效果 |

## 4. WSL 中需要执行的操作

在 WSL 项目目录中执行：

```bash
cd ~/projects/hadoop_project
```

如果你是从 Windows 工作区同步代码到 WSL，请先把本次改动后的 `backend/`、`frontend/`、`spark-jobs/`、`scripts/`、`docs/` 同步过去。

然后重新初始化 MySQL 结果表。注意：该脚本会重建结果表，适合当前开发阶段使用：

```bash
./scripts/mysql/init_result_tables.sh
```

重新同步 ADS 和地图维表到 MySQL：

```bash
./scripts/spark/sync_ads_to_mysql.sh
```

检查 MySQL 表是否有数据：

```bash
./scripts/mysql/check_result_tables.sh
```

建议重点确认以下表行数不为 0：

```text
map_area_node
map_route_edge
area_recommendation
area_overall_recommendation
area_time_slot_recommendation
```

重启后端：

```bash
./scripts/backend/run_backend.sh
```

启动前端：

```bash
./scripts/frontend/run_frontend.sh
```

访问：

```text
http://localhost:5173
```

## 5. 验证建议

后端接口验证：

```bash
curl "http://localhost:8081/api/map/areas?mode=daily&dt=2026-05-20" | head
curl "http://localhost:8081/api/map/areas?mode=overall" | head
curl "http://localhost:8081/api/map/routes" | head
```

前端页面验证：

- 页面顶部 KPI 正常显示。
- “深圳低空物流空间视图”中可以看到区域起降点。
- 起降点之间有低空航线连线。
- 鼠标悬停区域节点时可以看到推荐分、订单量、空域压力等信息。
- 切换“按日 / 总体”后，地图热度口径发生变化。

## 6. 当前边界

当前版本是无底图的经纬度坐标视图，适合作为项目内置演示和分析视图，但还不是严格意义上的真实地图组件。

后续可以继续增强：

- 接入真实地图底图。
- 基于订单起终点绘制更细粒度流向线。
- 增加区域热力面或网格热力。
- 支持按时段筛选地图热度。
- 将空域管制区域用半透明多边形覆盖到地图上。
- 加入航线风险筛选、状态筛选和节点详情抽屉。

## 7. 阶段结论

阶段 9.6 第一版已经把“区域推荐结果”推进到“空间分析视图”：前端可以同时表达深圳区域节点、低空航线、推荐热度和按日/总体口径，为后续接入真实地图、热力图、空域覆盖层和调度交互打下基础。

## 8. 问题修复记录

### 8.1 航线连线未显示

验证时发现区域热力点可以正常展示，但航线连线不明显或未显示。原因判断主要有两个：

1. 原实现使用 ECharts `lines` 系列叠加在普通二维经纬度坐标系上，在当前场景中不如散点稳定。
2. 航线接口虽然返回起终点区域 ID，但前端如果遇到字段大小写差异或起终点经纬度字段缺失，会过滤掉航线数据。

修复方式：

- 将航线绘制从 `lines` 系列调整为 `custom` 系列，直接按经纬度坐标绘制线段。
- 为区域和航线字段读取增加大小写兼容。
- 建立 `area_id -> 经纬度` 映射，当航线行缺少 `start_lng`、`start_lat`、`end_lng`、`end_lat` 时，通过起终点区域 ID 从区域节点中反查补全。
- 按风险等级给航线着色，低风险为绿色，中风险为黄色，高风险为红色。

对应修改：

- `frontend/src/charts.js`

验证时建议同时观察页面地图标题中的航线数量。如果航线数量为 0，应优先检查 `map_route_edge` 表和 `/api/map/routes` 接口；如果航线数量大于 0，则前端应能绘制出连线。

### 8.2 航线 tooltip 风险等级显示异常

航线改为 `custom` 系列后，`value` 字段用于保存绘线所需的起终点经纬度数组。原 tooltip 仍使用 `data.value` 展示风险等级，导致风险等级位置显示为坐标数组。

修复方式：

- 为航线数据补充独立的 `riskLevel` 字段。
- tooltip 中风险等级改为读取 `data.riskLevel`。
