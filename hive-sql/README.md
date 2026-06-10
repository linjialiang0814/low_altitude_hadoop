# Hive SQL 目录

本目录用于存放 Hive 数仓 SQL。

目录分层：

- `ods/`：原始数据层建表 SQL
- `dwd/`：明细清洗层 SQL
- `dws/`：汇总服务层 SQL
- `ads/`：应用结果层 SQL

## 执行顺序

```bash
hive -f hive-sql/00_create_database.sql
hive -f hive-sql/ods/01_create_ods_tables.sql
hive -f hive-sql/ods/02_repair_ods_partitions.sql
hive -f hive-sql/dwd/01_create_dwd_tables.sql
hive -f hive-sql/dwd/02_load_dwd_tables.sql
hive -f hive-sql/dws/01_create_dws_tables.sql
hive -f hive-sql/dws/02_load_dws_tables.sql
hive -f hive-sql/ads/01_create_ads_tables.sql
hive -f hive-sql/ads/02_load_ads_tables.sql
hive -f hive-sql/99_check_results.sql
```

也可以在项目根目录运行：

```bash
./scripts/hive/run_all_hive.sh
```
