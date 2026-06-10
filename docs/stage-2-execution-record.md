# 阶段 2 执行记录：HDFS 数据落地

## 1. 阶段目标

阶段 2 的目标是将阶段 1 生成的模拟 CSV 数据按照数仓规范上传到 HDFS，为后续 Hive ODS 外部表建设提供稳定的数据目录。

本阶段重点是完成：

```text
本地 CSV 数据
→ HDFS 项目根目录
→ ODS 主题目录
→ 日期分区目录
```

## 2. 当前完成内容

已完成 HDFS 初始化与上传脚本：

| 文件 | 说明 |
| --- | --- |
| `scripts/hdfs/init_hdfs_dirs.sh` | 创建项目 HDFS 根目录、ODS/DWD/DWS/ADS 目录 |
| `scripts/hdfs/upload_raw_data.sh` | 上传原始 CSV 到 HDFS ODS 路径 |
| `scripts/hdfs/list_ods_data.sh` | 查看 HDFS ODS 数据 |
| `scripts/README.md` | 补充 HDFS 脚本使用说明 |

## 3. 当前技术实现

### 3.1 使用技术

| 技术 | 用途 |
| --- | --- |
| Bash | 编写可复用 HDFS 操作脚本 |
| HDFS CLI | 创建目录、上传文件、查看文件 |
| awk | 按 CSV 中的 `dt` 字段拆分事实表 |
| WSL2 Ubuntu | 实际执行 Hadoop/HDFS 命令的运行环境 |

### 3.2 HDFS 根路径

默认 HDFS 根路径为：

```text
/data/low_altitude
```

目录结构：

```text
/data/low_altitude/
  ods/
    dim_area/
    uav_route/
    traffic_flow/
    delivery_order/
    weather/
    airspace_control/
  dwd/
  dws/
  ads/
```

## 4. ODS 路径规范

当前采用以下 ODS 路径规范。

### 4.1 维度表

维度表暂不按日期分区。

```text
/data/low_altitude/ods/dim_area/dim_area.csv
/data/low_altitude/ods/uav_route/uav_route.csv
```

### 4.2 事实表

事实表按 `dt` 日期字段分区。

```text
/data/low_altitude/ods/traffic_flow/dt=2026-05-20/traffic_flow.csv
/data/low_altitude/ods/delivery_order/dt=2026-05-20/delivery_order.csv
/data/low_altitude/ods/weather/dt=2026-05-20/weather.csv
```

如果生成多天数据，上传脚本会根据 CSV 中的 `dt` 字段自动拆分成多个日期分区。

## 5. 当前上传逻辑

### 5.1 维度表上传

`dim_area.csv` 和 `uav_route.csv` 直接上传到对应 ODS 目录。

原因：

- 维表数据量小。
- 第一版没有维表版本日期。
- Hive 建表时可以直接映射目录。

### 5.2 事实表上传

`traffic_flow.csv`、`delivery_order.csv`、`weather.csv` 会先根据 `dt` 字段拆分。

脚本逻辑：

```text
1. 读取 CSV 表头
2. 找到 dt 字段所在列
3. 按 dt 分组写入临时 CSV
4. 为每个 dt 创建 HDFS 分区目录
5. 上传对应分区文件
```

当前每个分区文件保留 CSV 表头。后续 Hive 建 ODS 表时需要设置跳过表头，或在加载前去除表头。

## 6. WSL 执行步骤

在 WSL 中执行前，先同步 Windows 项目目录：

```bash
cp -r /mnt/c/Users/lin/Desktop/hadoop_project/. ~/projects/hadoop_project/
cd ~/projects/hadoop_project
```

确认 Hadoop 服务已启动：

```bash
jps
```

正常应包含：

```text
NameNode
DataNode
ResourceManager
NodeManager
```

如果没有启动：

```bash
sudo service ssh start
start-dfs.sh
start-yarn.sh
```

给脚本增加执行权限：

```bash
chmod +x scripts/hdfs/*.sh
```

初始化 HDFS 目录：

```bash
./scripts/hdfs/init_hdfs_dirs.sh
```

上传原始数据：

```bash
./scripts/hdfs/upload_raw_data.sh
```

查看 ODS 数据：

```bash
./scripts/hdfs/list_ods_data.sh
```

也可以手动查看：

```bash
hdfs dfs -ls -R /data/low_altitude/ods
hdfs dfs -cat /data/low_altitude/ods/dim_area/dim_area.csv | head
hdfs dfs -cat /data/low_altitude/ods/delivery_order/dt=2026-05-20/delivery_order.csv | head
```

## 7. 当前验收标准

阶段 2 完成时，应该满足：

1. `/data/low_altitude` 目录存在。
2. `ods`、`dwd`、`dws`、`ads` 目录存在。
3. `dim_area` 和 `uav_route` 维表已上传。
4. `traffic_flow`、`delivery_order`、`weather` 已按 `dt` 分区上传。
5. 可以通过 `hdfs dfs -cat` 查看上传后的 CSV 内容。

## 8. 当前局限

第一版 HDFS 落地方案仍然比较轻量，存在以下局限：

1. 当前使用 CSV，存储效率和查询性能不如 Parquet。
2. 分区文件仍保留表头，Hive 建表时需要处理。
3. 当前上传脚本是覆盖式上传，适合开发环境，不适合生产增量写入。
4. 暂未记录数据批次号、生成时间、数据来源等元信息。
5. 暂未实现数据落地后的自动行数校验。
6. 暂未接入 Flume 或 Kafka，数据来源仍是本地生成文件。

## 9. 后续扩展方向

### 9.1 增加落地校验脚本

后续可以增加：

```text
scripts/hdfs/validate_hdfs_data.sh
```

校验内容：

- HDFS 文件是否存在。
- 每个分区文件行数是否符合预期。
- 本地 CSV 行数与 HDFS 分区行数是否一致。

技术栈：

```text
Bash + hdfs dfs + wc
```

### 9.2 切换为 Parquet 格式

后续可以在 Spark 阶段将 ODS CSV 转为 Parquet。

增强价值：

- 查询更快。
- 存储更省。
- 字段类型更明确。

技术栈：

```text
Spark / PySpark + Parquet
```

### 9.3 增加数据批次管理

后续可以引入批次字段或批次目录：

```text
batch_id=20260520120000
```

用于记录每次数据生成和上传的批次。

### 9.4 引入 Flume 或 Kafka

当前是文件批量上传。后续可以扩展为：

```text
Python 模拟日志
→ Flume 采集
→ HDFS
```

或：

```text
Python 模拟实时消息
→ Kafka
→ Spark Structured Streaming
→ HDFS / MySQL
```

这些属于增强阶段，不影响 MVP。

## 10. 常见问题

### 10.1 上传脚本提示 No dt column found

如果执行：

```bash
./scripts/hdfs/upload_raw_data.sh
```

最后提示：

```text
No dt column found
```

通常不是事实表中真的没有 `dt` 字段，而是 CSV 文件来自 Windows 或经过 Windows 工具处理，表头最后一列可能变成了：

```text
dt\r
```

脚本用 `awk` 查找列名时，`dt\r` 不等于 `dt`，因此会认为没有 `dt` 列。

可以先检查表头：

```bash
head -n 1 data-samples/raw/traffic_flow.csv | cat -A
head -n 1 data-samples/raw/delivery_order.csv | cat -A
head -n 1 data-samples/raw/weather.csv | cat -A
```

如果行尾看到 `^M`，说明是 CRLF 换行。

解决方式：

```bash
sudo apt install -y dos2unix
dos2unix data-samples/raw/*.csv
dos2unix scripts/hdfs/*.sh
```

然后重新执行：

```bash
./scripts/hdfs/upload_raw_data.sh
```

当前版本的 `upload_raw_data.sh` 已经内置了对 `\r` 和 UTF-8 BOM 的处理，但仍建议在 WSL 中统一使用 LF 换行，减少后续 Hive 建表和数据读取问题。

如果上传脚本在 `No dt column found` 时提前退出，那么事实表通常还没有上传成功，因此下面的路径不存在是正常现象：

```bash
/data/low_altitude/ods/delivery_order/dt=2026-05-20/delivery_order.csv
```

重新上传成功后再验证：

```bash
hdfs dfs -ls -R /data/low_altitude/ods/delivery_order
hdfs dfs -cat /data/low_altitude/ods/delivery_order/dt=2026-05-20/delivery_order.csv | head
```

## 11. 阶段结论

阶段 2 已经完成 HDFS 数据落地脚本设计，可以将阶段 1 生成的模拟数据按照 ODS 规范上传到 HDFS。

下一阶段应进入：

```text
阶段 3：Hive 数仓建设
```

主要任务是创建 Hive 数据库和 ODS 外部表，映射当前 HDFS ODS 数据路径，然后继续建设 DWD、DWS 和 ADS 分层表。
