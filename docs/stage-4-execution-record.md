# 阶段 4 执行记录：MapReduce 基础统计

## 1. 阶段目标

阶段 4 的目标是实现一个 Hadoop 原生 MapReduce 批处理任务，用于体现项目不只是使用 Hive 和 Spark，也保留了 Hadoop MapReduce 的基础离线计算能力。

本阶段选择的 MVP 任务是：

```text
按日期和起点区域统计配送订单数量
```

该任务读取 HDFS ODS 层中的 `delivery_order` 原始数据，输出每个日期、每个起点区域的订单数量。

## 2. 当前完成内容

已完成 Java MapReduce 工程和运行脚本：

| 文件 | 说明 |
| --- | --- |
| `hadoop-mapreduce/pom.xml` | Maven 工程配置 |
| `hadoop-mapreduce/src/main/java/com/lowaltitude/mapreduce/AreaOrderCountJob.java` | 区域订单量统计任务 |
| `hadoop-mapreduce/README.md` | MapReduce 模块说明 |
| `scripts/mapreduce/build_mapreduce.sh` | 构建 MapReduce Jar |
| `scripts/mapreduce/run_area_order_count.sh` | 提交 MapReduce 任务 |
| `scripts/mapreduce/show_area_order_count.sh` | 查看任务输出 |

## 3. 当前技术实现

### 3.1 使用技术

| 技术 | 用途 |
| --- | --- |
| Java 8 | 编写 MapReduce 任务 |
| Hadoop MapReduce API | 实现 Mapper、Reducer、Job |
| Maven | 构建 Jar 包 |
| YARN | 运行 MapReduce 任务 |
| HDFS | 读取输入数据、写入统计结果 |
| Bash | 封装构建和运行脚本 |

### 3.2 Maven 依赖

当前使用：

```xml
<dependency>
    <groupId>org.apache.hadoop</groupId>
    <artifactId>hadoop-client</artifactId>
    <version>3.3.6</version>
    <scope>provided</scope>
</dependency>
```

`provided` 的原因是运行时由 Hadoop 集群环境提供 Hadoop 相关 Jar，项目 Jar 只需要包含自己的业务代码。

## 4. 输入与输出

### 4.1 输入路径

默认输入路径：

```text
/data/low_altitude/ods/delivery_order
```

该目录下按日期分区：

```text
/data/low_altitude/ods/delivery_order/dt=2026-05-20/delivery_order.csv
```

MapReduce 任务已启用递归读取：

```java
conf.setBoolean("mapreduce.input.fileinputformat.input.dir.recursive", true);
```

因此可以直接读取整个 `delivery_order` ODS 目录。

### 4.2 输出路径

默认输出路径：

```text
/data/low_altitude/mapreduce/area_order_count
```

输出格式：

```text
dt    area_id    order_count
```

示例：

```text
2026-05-20    A001    81
```

## 5. 计算逻辑

Mapper 逻辑：

```text
1. 读取一行 delivery_order CSV
2. 跳过表头
3. 解析 start_area_id、order_status、dt
4. 过滤 cancelled 订单
5. 输出 key = dt + area_id，value = 1
```

Reducer 逻辑：

```text
1. 按 key 聚合
2. 累加 value
3. 输出区域订单数量
```

当前统计口径：

```text
按订单起点区域 start_area_id 统计
排除 order_status = cancelled 的订单
```

该口径与 Hive DWS 层的区域订单统计保持一致。

## 6. WSL 执行步骤

在 WSL 中同步项目最新代码：

```bash
cd ~/projects/hadoop_project

cp -r /mnt/c/Users/lin/Desktop/hadoop_project/hadoop-mapreduce .
cp -r /mnt/c/Users/lin/Desktop/hadoop_project/scripts .
cp -r /mnt/c/Users/lin/Desktop/hadoop_project/docs .
cp /mnt/c/Users/lin/Desktop/hadoop_project/README.md .
```

处理脚本换行并添加执行权限：

```bash
dos2unix scripts/mapreduce/*.sh
chmod +x scripts/mapreduce/*.sh
```

确认 Hadoop 和 YARN 已启动：

```bash
jps
```

如果未启动：

```bash
sudo service ssh start
start-dfs.sh
start-yarn.sh
```

确认输入数据存在：

```bash
hdfs dfs -ls -R /data/low_altitude/ods/delivery_order
```

构建 MapReduce Jar：

```bash
./scripts/mapreduce/build_mapreduce.sh
```

如果首次构建，Maven 需要下载依赖，耗时会更久。

提交任务：

```bash
./scripts/mapreduce/run_area_order_count.sh
```

注意：当前 Jar 的 `MANIFEST.MF` 已经声明主类 `com.lowaltitude.mapreduce.AreaOrderCountJob`，因此提交命令不需要再额外传主类名。正确形式是：

```bash
hadoop jar hadoop-mapreduce/target/hadoop-mapreduce-1.0.0.jar \
  /data/low_altitude/ods/delivery_order \
  /data/low_altitude/mapreduce/area_order_count
```

如果额外传入主类名，程序会收到 3 个参数并打印：

```text
Usage: AreaOrderCountJob <input> <output>
```

此时任务并没有真正提交成功，也不会生成输出目录。

查看结果：

```bash
./scripts/mapreduce/show_area_order_count.sh
```

也可以手动查看：

```bash
hdfs dfs -cat /data/low_altitude/mapreduce/area_order_count/part-r-00000 | head
```

## 7. 验证方式

### 7.1 查看 YARN 任务

在 Windows 浏览器访问：

```text
http://localhost:8088
```

应能看到任务名称：

```text
area-order-count
```

### 7.2 查看 HDFS 输出

```bash
hdfs dfs -ls /data/low_altitude/mapreduce/area_order_count
hdfs dfs -cat /data/low_altitude/mapreduce/area_order_count/part-r-00000 | head
```

### 7.3 与 Hive 结果对照

可以在 Hive 中执行类似查询进行对照：

```sql
USE low_altitude_logistics;

SELECT
    dt,
    start_area_id,
    COUNT(*) AS order_count
FROM dwd_delivery_order
WHERE order_status <> 'cancelled'
GROUP BY dt, start_area_id
ORDER BY dt, start_area_id
LIMIT 20;
```

MapReduce 输出应与 Hive 查询口径基本一致。

## 8. 当前局限

当前 MapReduce 任务是 MVP 版本，存在以下局限：

1. CSV 解析使用简单 `split`，不支持字段中包含逗号的复杂 CSV。
2. 只实现一个基础统计任务，复杂分析仍交给 Spark。
3. 输出为 Text 格式，未写入 Hive 表。
4. 当前只按起点区域统计，未统计终点区域或起终点 OD 对。
5. 当前未加入单元测试。

这些局限符合本阶段目标，因为 MapReduce 在本项目中主要用于展示 Hadoop 原生批处理能力，而不是承担主分析链路。

## 9. 后续扩展方向

### 9.1 增加 OD 订单统计

后续可以增加：

```text
按 start_area_id + end_area_id 统计订单量
```

用途：

- 分析区域间配送需求。
- 辅助低空航线规划。

### 9.2 增加航线订单统计

可以增加：

```text
按 route_id 统计可低空配送订单量
```

用途：

- 评估航线利用率。
- 与 `ads_route_efficiency_rank` 对照。

### 9.3 引入更稳健 CSV 解析

如果后续字段中可能出现逗号，可以引入 OpenCSV。

技术栈：

```text
Java + OpenCSV
```

MVP 阶段暂不需要。

### 9.4 输出结果映射到 Hive

后续可以将 MapReduce 输出目录创建为 Hive 外部表：

```text
ods / dws_mapreduce_area_order_count
```

这样可以在 Hive 中直接查询 MapReduce 结果，并和 DWS 表对照。

## 10. 阶段结论

阶段 4 已完成 Hadoop 原生 MapReduce 基础统计任务。该任务读取 HDFS ODS 配送订单数据，按日期和起点区域统计订单量，并将结果输出到 HDFS。

下一阶段应进入：

```text
阶段 5：Spark 主分析任务
```

阶段 5 将使用 Spark 完成多源数据关联和区域推荐评分计算。虽然当前 Hive ADS 已经实现了第一版评分，但 Spark 阶段会进一步体现 Spark 在多表关联和复杂分析中的主力计算作用。
