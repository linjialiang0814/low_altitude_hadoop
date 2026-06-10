# MapReduce 模块

本目录用于存放 Hadoop MapReduce 任务。

MVP 阶段已实现：

- 按日期和起点区域统计配送订单数量

该任务用于体现 Hadoop 原生批处理能力，主分析逻辑仍由 Spark 承担。

## 构建

在 WSL 项目根目录执行：

```bash
cd hadoop-mapreduce
mvn clean package
```

生成 Jar：

```text
hadoop-mapreduce/target/hadoop-mapreduce-1.0.0.jar
```

## 运行

输入路径：

```text
/data/low_altitude/ods/delivery_order
```

输出路径：

```text
/data/low_altitude/mapreduce/area_order_count
```

执行：

```bash
hdfs dfs -rm -r -f /data/low_altitude/mapreduce/area_order_count

hadoop jar target/hadoop-mapreduce-1.0.0.jar \
  /data/low_altitude/ods/delivery_order \
  /data/low_altitude/mapreduce/area_order_count
```

查看结果：

```bash
hdfs dfs -cat /data/low_altitude/mapreduce/area_order_count/part-r-00000 | head
```

输出格式：

```text
dt    area_id    order_count
```

实际输出中 `dt` 和 `area_id` 是 key 的两个字段，后面是订单数量。
