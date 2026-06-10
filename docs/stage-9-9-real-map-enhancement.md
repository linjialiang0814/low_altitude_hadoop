# 阶段 9.9 执行记录：真实地图底图与动态航线展示

## 1. 阶段目标

阶段 9.6 已经使用 ECharts 经纬度坐标系展示深圳区域节点、热力点和航线连线。阶段 9.9 将其升级为真实地图底图，并将阶段 9.8 的动态航线综合评分接入地图。

## 2. 技术选型

前端使用：

- Leaflet `1.9.4`
- OpenStreetMap 地图瓦片
- Vue 生命周期管理地图实例

当前方案不需要申请地图 API Key，适合本地开发和课程项目演示。浏览器需要能够访问 OpenStreetMap 瓦片服务。

## 3. 地图展示能力

真实地图新增：

- 深圳地图底图。
- 区域起降点。
- 区域推荐热度光晕。
- 航线连线。
- 航线状态筛选：全部、正常、受限、关闭。
- 区域节点弹窗。
- 航线动态指标弹窗。

航线视觉规则：

| 表现 | 含义 |
| --- | --- |
| 绿色航线 | 综合推荐分高 |
| 黄色航线 | 综合推荐分中等 |
| 红色航线 | 推荐分低或风险较高 |
| 实线 | 使用真实飞行记录 |
| 虚线 | 没有当天飞行记录，使用静态航线回退值 |

## 4. 后端接口增强

地图航线接口支持日期和状态参数：

```text
GET /api/map/routes?dt=2026-05-20
GET /api/map/routes?dt=2026-05-20&status=active
```

后端会关联：

```text
map_route_edge
+ map_area_node
+ route_efficiency_rank
```

接口新增动态字段：

- `flight_count`
- `metric_source`
- `route_recommend_score`
- `route_recommend_level`

## 5. 涉及文件

- `frontend/package.json`
- `frontend/src/main.js`
- `frontend/src/logistics-map.js`
- `frontend/src/api.js`
- `frontend/src/App.vue`
- `frontend/src/styles.css`
- `backend/src/main/java/com/lowaltitude/backend/controller/AnalysisController.java`
- `backend/src/main/java/com/lowaltitude/backend/service/AnalysisService.java`

## 6. WSL 执行步骤

阶段 9.8 已验证后，不需要重新运行 Hadoop、Hive、Spark 或 MySQL。同步代码到 WSL 后执行：

```bash
cd ~/projects/hadoop_project

./scripts/frontend/install_frontend.sh
./scripts/backend/run_backend.sh
./scripts/frontend/run_frontend.sh
```

新增 Leaflet 依赖，因此必须重新执行一次前端安装脚本。

访问：

```text
http://localhost:5173
```

后端接口验证：

```bash
curl "http://localhost:8081/api/map/routes?dt=2026-05-20" | head
curl "http://localhost:8081/api/map/routes?dt=2026-05-20&status=active" | head
```

## 7. 验证预期

- 可以看到深圳真实地图底图。
- 地图上存在区域热度光晕和起降点。
- 起降点之间存在航线连线。
- 点击区域节点可以查看区域推荐分、订单量和空域压力。
- 点击航线可以查看综合推荐分、实际飞行次数、成功率、平均耗时、风险等级和指标来源。
- 切换日期后，航线动态指标随日期变化。
- 切换航线状态后，地图仅展示对应状态航线。

## 8. 当前边界

- 当前热力展示采用区域节点光晕，不是连续网格热力面。
- 航线仍然使用区域起终点直线连接，不是实际轨迹折线。
- OpenStreetMap 瓦片需要联网访问。
- 当前未展示空域管制多边形覆盖层。

后续可以继续增加空域管制覆盖层、时段筛选、航线详情侧栏和真实轨迹数据。
