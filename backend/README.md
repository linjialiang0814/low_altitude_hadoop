# 后端模块

本目录存放 Spring Boot 后端服务，数据来源为 MySQL 结果库。

## 技术栈

- Java 8
- Spring Boot 2.7.18
- Spring Web
- Spring JDBC
- MySQL Connector/J

## 接口

| 接口 | 说明 |
| --- | --- |
| `GET /api/health` | 健康检查 |
| `GET /api/overview` | 总览指标 |
| `GET /api/areas/recommendation` | 区域推荐排名 |
| `GET /api/routes/efficiency` | 航线效率排行 |
| `GET /api/delivery/compare` | 配送方式对比 |
| `GET /api/traffic/pressure` | 交通压力统计 |

查询参数：

| 参数 | 说明 |
| --- | --- |
| `dt` | 可选，日期，如 `2026-05-20`；不传则使用最新日期 |
| `limit` | 可选，列表数量，默认 10，最大 100 |

## 运行

在 WSL 项目根目录执行：

```bash
cd backend
mvn spring-boot:run
```

也可以使用脚本：

```bash
./scripts/backend/run_backend.sh
```

默认端口：

```text
8081
```

验证：

```bash
curl http://localhost:8081/api/health
curl http://localhost:8081/api/overview
curl "http://localhost:8081/api/areas/recommendation?limit=5"
```
