# 阶段 8 执行记录：前端可视化

## 1. 阶段目标

阶段 8 的目标是构建 Vue + ECharts 前端页面，调用阶段 7 的 Spring Boot API，展示智慧交通与低空物流协同分析结果。

本阶段链路：

```text
Spring Boot REST API
→ Vue 前端
→ ECharts 图表
→ 分析控制台
```

## 2. 当前完成内容

已完成前端 MVP：

| 文件 | 说明 |
| --- | --- |
| `frontend/package.json` | Vite + Vue + ECharts 项目配置 |
| `frontend/index.html` | 前端入口 HTML |
| `frontend/src/main.js` | Vue 启动入口 |
| `frontend/src/App.vue` | 单页分析控制台 |
| `frontend/src/api.js` | 后端 API 调用封装 |
| `frontend/src/charts.js` | ECharts 图表配置 |
| `frontend/src/styles.css` | 页面样式 |
| `scripts/frontend/install_frontend.sh` | 安装前端依赖 |
| `scripts/frontend/run_frontend.sh` | 启动前端开发服务器 |
| `scripts/frontend/build_frontend.sh` | 构建前端静态文件 |

## 3. 当前技术实现

| 技术 | 用途 |
| --- | --- |
| Vue 3 | 前端 UI 构建 |
| Vite | 前端开发服务器和构建工具 |
| ECharts | 数据图表 |
| Fetch API | 调用 Spring Boot 后端接口 |
| CSS Grid | 页面布局 |

## 4. 页面功能

当前页面是一个分析控制台，包含：

1. 总览 KPI
2. 区域推荐排名柱状图
3. 地面配送与低空配送对比图
4. 航线稳定性排行图
5. 交通压力折线图
6. 推荐区域明细表
7. 日期选择和刷新

页面默认使用后端最新日期数据。如果选择日期，则按照指定 `dt` 查询。

## 5. 调用接口

当前前端调用以下接口：

| 接口 | 用途 |
| --- | --- |
| `GET /api/overview` | 总览 KPI |
| `GET /api/areas/recommendation` | 区域推荐排名和明细 |
| `GET /api/delivery/compare` | 配送方式对比 |
| `GET /api/routes/efficiency` | 航线稳定性排行 |
| `GET /api/traffic/pressure` | 交通压力分析 |

默认后端地址：

```text
http://localhost:8081
```

可通过环境变量修改：

```bash
VITE_API_BASE=http://localhost:8081 npm run dev
```

## 6. WSL 执行步骤

在 WSL 中同步项目最新代码：

```bash
cd ~/projects/hadoop_project

cp -r /mnt/c/Users/lin/Desktop/hadoop_project/frontend .
cp -r /mnt/c/Users/lin/Desktop/hadoop_project/scripts .
cp -r /mnt/c/Users/lin/Desktop/hadoop_project/docs .
cp /mnt/c/Users/lin/Desktop/hadoop_project/README.md .
```

处理脚本换行并添加执行权限：

```bash
dos2unix scripts/frontend/*.sh
chmod +x scripts/frontend/*.sh
```

确认后端正在运行：

```bash
curl http://localhost:8081/api/health
```

安装前端依赖：

```bash
./scripts/frontend/install_frontend.sh
```

启动前端：

```bash
./scripts/frontend/run_frontend.sh
```

Windows 浏览器访问：

```text
http://localhost:5173
```

## 7. 构建方式

如果需要构建静态文件：

```bash
./scripts/frontend/build_frontend.sh
```

输出目录：

```text
frontend/dist
```

## 8. 当前局限

当前前端是 MVP 版本，存在以下局限：

1. 单页面展示，未做复杂路由。
2. 未引入组件库。
3. 暂无地图底图和真实地理轨迹。
4. 暂无登录权限。
5. 暂无接口错误细分提示。
6. 图表以分析展示为主，交互筛选较少。

## 9. 常见问题

### 9.1 Vite 报 Failed to parse source for import analysis

如果访问前端时出现：

```text
[plugin:vite:import-analysis] Failed to parse source for import analysis because the content contains invalid JS syntax.
Install @vitejs/plugin-vue to handle .vue files.
```

说明 Vite 没有启用 Vue 插件，导致 `.vue` 文件被当成普通 JavaScript 解析。

解决方式是确认存在：

```text
frontend/vite.config.js
```

内容：

```js
import { defineConfig } from 'vite'
import vue from '@vitejs/plugin-vue'

export default defineConfig({
  plugins: [vue()],
})
```

然后重新启动前端：

```bash
cd frontend
npm run dev
```

如果开发服务器已经运行，需要先按 `Ctrl+C` 停止，再重新启动。

## 10. 后续扩展方向

### 10.1 增加地图可视化

后续可以接入：

```text
高德地图 / Mapbox / Leaflet
```

展示区域热力、无人机航线和起降点。

### 10.2 增加路由和多页面

可以拆成：

- 总览页
- 区域分析页
- 航线分析页
- 配送对比页

### 10.3 增加筛选器

可以增加：

- 日期范围
- 区域类型
- 推荐等级
- 航线状态

### 10.4 增加生产部署

后续可以将 `frontend/dist` 交给 Nginx 部署，或由 Spring Boot 托管静态资源。

## 11. 阶段结论

阶段 8 已完成前端可视化 MVP。当前项目已经可以从后端接口读取 MySQL 结果数据，并用 Vue + ECharts 展示核心分析结果。

下一阶段应进入：

```text
阶段 9：自动化与增强
```

阶段 9 将重点整理一键运行脚本、演示流程文档，并考虑是否加入地图、调度或实时计算增强能力。
