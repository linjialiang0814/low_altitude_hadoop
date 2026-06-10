# 阶段 7 执行记录：后端接口

## 1. 阶段目标

阶段 7 的目标是基于 MySQL 结果库构建 Spring Boot 后端服务，为前端可视化提供 REST API。

本阶段链路：

```text
MySQL 结果表
→ Spring Boot 后端
→ REST API
→ 前端页面
```

## 2. 当前完成内容

已完成 Spring Boot 后端 MVP：

| 文件 | 说明 |
| --- | --- |
| `backend/pom.xml` | Spring Boot Maven 工程配置 |
| `backend/src/main/resources/application.yml` | 服务端口和 MySQL 数据源配置 |
| `backend/src/main/java/com/lowaltitude/backend/LowAltitudeBackendApplication.java` | 启动类 |
| `backend/src/main/java/com/lowaltitude/backend/controller/AnalysisController.java` | REST Controller |
| `backend/src/main/java/com/lowaltitude/backend/service/AnalysisService.java` | MySQL 查询服务 |
| `scripts/backend/run_backend.sh` | 启动后端 |
| `scripts/backend/build_backend.sh` | 构建后端 Jar |
| `scripts/backend/check_backend_api.sh` | 检查接口 |

## 3. 当前技术实现

### 3.1 使用技术

| 技术 | 用途 |
| --- | --- |
| Java 8 | 后端开发语言 |
| Spring Boot 2.7.18 | 后端服务框架 |
| Spring Web | REST API |
| Spring JDBC | 查询 MySQL 结果表 |
| MySQL Connector/J | MySQL 数据库连接 |
| Maven | 构建和运行后端工程 |

### 3.2 为什么使用 Spring JDBC

当前没有使用 MyBatis 或 JPA，而是使用 `JdbcTemplate`。

原因：

- MVP 阶段接口以查询结果表为主，SQL 简单清晰。
- 避免引入过多框架和配置。
- 和 MySQL 结果表直接对应，便于理解数据流。
- 后续如果接口变复杂，再引入 MyBatis 更合适。

## 4. 数据来源

后端读取阶段 6 同步到 MySQL 的 3 张结果表：

| MySQL 表 | 用途 |
| --- | --- |
| `area_recommendation` | 区域推荐评分、交通压力、总览指标 |
| `delivery_mode_compare` | 地面配送与低空配送效率对比 |
| `route_efficiency_rank` | 航线效率排行 |

默认数据库：

```text
low_altitude_logistics
```

默认用户：

```text
low_altitude_app
```

默认密码：

```text
low_altitude_app_123
```

## 5. API 设计

### 5.1 健康检查

```text
GET /api/health
```

用途：确认后端服务和数据库连接可用。

### 5.2 总览指标

```text
GET /api/overview
GET /api/overview?dt=2026-05-20
```

返回内容：

- 日期
- 区域数量
- 总订单量
- 低空可配送订单数
- 平均推荐评分
- 平均节省时间
- 平均拥堵指数
- 推荐评分最高区域

### 5.3 区域推荐排名

```text
GET /api/areas/recommendation
GET /api/areas/recommendation?dt=2026-05-20&limit=5
```

返回内容来自：

```text
area_recommendation
```

排序：

```text
area_recommend_score DESC
```

### 5.4 航线效率排行

```text
GET /api/routes/efficiency
GET /api/routes/efficiency?dt=2026-05-20&limit=5
```

返回内容来自：

```text
route_efficiency_rank
```

排序：

```text
route_stability_score DESC, route_order_count DESC
```

### 5.5 配送方式对比

```text
GET /api/delivery/compare
GET /api/delivery/compare?dt=2026-05-20&limit=5
```

返回内容来自：

```text
delivery_mode_compare
```

排序：

```text
avg_saved_time_min DESC
```

### 5.6 交通压力统计

```text
GET /api/traffic/pressure
GET /api/traffic/pressure?dt=2026-05-20&limit=5
```

返回内容来自：

```text
area_recommendation
```

排序：

```text
avg_congestion_index DESC
```

## 6. WSL 执行步骤

在 WSL 中同步项目最新代码：

```bash
cd ~/projects/hadoop_project

cp -r /mnt/c/Users/lin/Desktop/hadoop_project/backend .
cp -r /mnt/c/Users/lin/Desktop/hadoop_project/scripts .
cp -r /mnt/c/Users/lin/Desktop/hadoop_project/docs .
cp /mnt/c/Users/lin/Desktop/hadoop_project/README.md .
```

处理脚本换行并添加执行权限：

```bash
dos2unix scripts/backend/*.sh
chmod +x scripts/backend/*.sh
```

确认 MySQL 已启动，且阶段 6 结果表有数据：

```bash
sudo service mysql status
./scripts/mysql/check_result_tables.sh
```

启动后端：

```bash
./scripts/backend/run_backend.sh
```

后端默认端口：

```text
8081
```

另开一个 WSL 终端检查接口：

```bash
cd ~/projects/hadoop_project
./scripts/backend/check_backend_api.sh
```

也可以在 Windows 浏览器访问：

```text
http://localhost:8081/api/health
http://localhost:8081/api/overview
http://localhost:8081/api/areas/recommendation?limit=5
```

## 7. 构建方式

如果需要打包：

```bash
./scripts/backend/build_backend.sh
```

生成：

```text
backend/target/backend-1.0.0.jar
```

运行 Jar：

```bash
java -jar backend/target/backend-1.0.0.jar
```

## 8. 配置说明

默认配置位于：

```text
backend/src/main/resources/application.yml
```

核心配置：

```yaml
server:
  port: 8081

spring:
  datasource:
    url: jdbc:mysql://localhost:3306/low_altitude_logistics
    username: ${MYSQL_USER:low_altitude_app}
    password: ${MYSQL_PASSWORD:low_altitude_app_123}
```

如需修改数据库用户和密码，可以使用环境变量：

```bash
MYSQL_USER=your_user MYSQL_PASSWORD=your_password ./scripts/backend/run_backend.sh
```

## 9. 当前局限

当前后端是 MVP 版本，存在以下局限：

1. 未做统一异常响应格式。
2. 未做接口参数复杂校验。
3. 未引入 MyBatis 或 JPA。
4. 未做分页对象封装。
5. 未做用户登录和权限控制。
6. 未做接口文档工具，例如 Swagger / OpenAPI。
7. 返回字段直接来自 SQL Map，字段命名与数据库一致。

## 10. 后续扩展方向

### 10.1 引入统一响应结构

后续可以统一返回：

```json
{
  "code": 0,
  "message": "success",
  "data": {}
}
```

### 10.2 引入 MyBatis

当 SQL 和接口增加后，可以引入 MyBatis：

```text
Controller → Service → Mapper → MySQL
```

### 10.3 增加 OpenAPI 文档

可以引入 `springdoc-openapi` 或 Swagger，自动生成接口文档。

### 10.4 增加缓存

区域推荐排名、航线排行等查询可以使用 Redis 缓存。

### 10.5 增加权限控制

后续如果做管理端，可以加入：

```text
Spring Security + JWT
```

## 11. 阶段结论

阶段 7 已完成 Spring Boot 后端接口 MVP。当前项目已经可以从 MySQL 结果库读取真实分析结果，并通过 REST API 提供给前端。

下一阶段应进入：

```text
阶段 8：前端可视化
```

阶段 8 将使用 Vue + ECharts 调用后端 API，展示总览、区域推荐、航线排行和配送方式对比。

