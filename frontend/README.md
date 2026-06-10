# 前端模块

本目录存放 Vue + ECharts 前端项目，调用 Spring Boot 后端接口展示分析结果。

## 技术栈

- Vue 3
- Vite
- ECharts

## 页面内容

- 平台总览 KPI
- 区域推荐排名
- 地面配送与低空配送对比
- 航线稳定性排行
- 交通压力分析
- 推荐区域明细表

## 运行

在 WSL 项目根目录执行：

```bash
cd frontend
npm install
npm run dev
```

也可以使用脚本：

```bash
./scripts/frontend/run_frontend.sh
```

默认访问地址：

```text
http://localhost:5173
```

默认后端地址：

```text
http://localhost:8081
```

如需修改后端地址：

```bash
VITE_API_BASE=http://localhost:8081 npm run dev
```
