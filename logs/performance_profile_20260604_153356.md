# Step11.2 Performance Resource Profile

- Run ID: 20260604_153356
- Project root: /home/lin/projects/hadoop_project
- HDFS root: /data/low_altitude
- Hive database: low_altitude_logistics
- MySQL database: low_altitude_logistics
- Generated at: 2026-06-04 15:33:56


## System Memory

```text
$ free -h
               total        used        free      shared  buff/cache   available
Mem:           7.7Gi       3.2Gi       4.0Gi       3.0Mi       416Mi       4.3Gi
Swap:          2.0Gi          0B       2.0Gi
```

## Disk Usage

```text
$ df -h
Filesystem      Size  Used Avail Use% Mounted on
none            3.9G     0  3.9G   0% /usr/lib/modules/6.6.114.1-microsoft-standard-WSL2
none            3.9G  4.0K  3.9G   1% /mnt/wsl
drivers         201G  165G   36G  83% /usr/lib/wsl/drivers
/dev/sdd       1007G  8.9G  947G   1% /
none            3.9G   60K  3.9G   1% /mnt/wslg
none            3.9G     0  3.9G   0% /usr/lib/wsl/lib
rootfs          3.9G  2.8M  3.9G   1% /init
none            3.9G  660K  3.9G   1% /run
none            3.9G     0  3.9G   0% /run/lock
none            3.9G     0  3.9G   0% /run/shm
none            3.9G   80K  3.9G   1% /mnt/wslg/versions.txt
none            3.9G   80K  3.9G   1% /mnt/wslg/doc
C:\             201G  165G   36G  83% /mnt/c
D:\             275G  182G   93G  67% /mnt/d
tmpfs           784M  8.0K  784M   1% /run/user/1000
```

## Project Local Size

```text
$ du -sh /home/lin/projects/hadoop_project
113M	/home/lin/projects/hadoop_project
```

## Pipeline Logs Size

```text
$ du -sh /home/lin/projects/hadoop_project/logs
12K	/home/lin/projects/hadoop_project/logs
```

## HDFS Root Count

```text
$ hdfs dfs -count -q /data/low_altitude
        none             inf            none             inf           44           35             944146 /data/low_altitude
```

## HDFS Root Size

```text
$ hdfs dfs -du -h -s /data/low_altitude
922.0 K  922.0 K  /data/low_altitude
```

## HDFS Layer Size

```text
$ hdfs dfs -du -h /data/low_altitude
0        0        /data/low_altitude/ads
0        0        /data/low_altitude/dwd
0        0        /data/low_altitude/dws
13       13       /data/low_altitude/hadoop-test.txt
1.7 K    1.7 K    /data/low_altitude/mapreduce
920.3 K  920.3 K  /data/low_altitude/ods
```

## Hive Row Counts

```text
$ hive -e "
USE low_altitude_logistics;
SELECT 'dwd_delivery_order' AS table_name, COUNT(*) AS row_count FROM dwd_delivery_order
UNION ALL SELECT 'dwd_traffic_flow', COUNT(*) FROM dwd_traffic_flow
UNION ALL SELECT 'dwd_weather', COUNT(*) FROM dwd_weather
UNION ALL SELECT 'dwd_airspace_control', COUNT(*) FROM dwd_airspace_control
UNION ALL SELECT 'dwd_uav_flight_record', COUNT(*) FROM dwd_uav_flight_record
UNION ALL SELECT 'dws_area_day_stats', COUNT(*) FROM dws_area_day_stats
UNION ALL SELECT 'dws_route_day_stats', COUNT(*) FROM dws_route_day_stats
UNION ALL SELECT 'dws_area_time_slot_stats', COUNT(*) FROM dws_area_time_slot_stats
UNION ALL SELECT 'spark_ads_area_recommendation', COUNT(*) FROM spark_ads_area_recommendation
UNION ALL SELECT 'spark_ads_route_efficiency_rank', COUNT(*) FROM spark_ads_route_efficiency_rank;
"
SLF4J: Class path contains multiple SLF4J bindings.
SLF4J: Found binding in [jar:file:/opt/bigdata/apache-hive-3.1.3-bin/lib/log4j-slf4j-impl-2.17.1.jar!/org/slf4j/impl/StaticLoggerBinder.class]
SLF4J: Found binding in [jar:file:/opt/bigdata/hadoop-3.3.6/share/hadoop/common/lib/slf4j-reload4j-1.7.36.jar!/org/slf4j/impl/StaticLoggerBinder.class]
SLF4J: See http://www.slf4j.org/codes.html#multiple_bindings for an explanation.
SLF4J: Actual binding is of type [org.apache.logging.slf4j.Log4jLoggerFactory]
Hive Session ID = 3618c328-f662-4880-97ee-2c040cf72d84

Logging initialized using configuration in jar:file:/opt/bigdata/apache-hive-3.1.3-bin/lib/hive-common-3.1.3.jar!/hive-log4j2.properties Async: true
Hive Session ID = f0d0f9a6-8365-4b9f-9604-81b5da10d201
OK
Time taken: -0.095 seconds
Query ID = lin_20260604153416_9acdf232-ec91-483b-a8a2-bc381b74b33c
Total jobs = 11
Launching Job 1 out of 11
Number of reduce tasks determined at compile time: 1
In order to change the average load for a reducer (in bytes):
  set hive.exec.reducers.bytes.per.reducer=<number>
In order to limit the maximum number of reducers:
  set hive.exec.reducers.max=<number>
In order to set a constant number of reducers:
  set mapreduce.job.reduces=<number>
Starting Job = job_1780558393232_0001, Tracking URL = http://LAPTOP-LIN.localdomain:8088/proxy/application_1780558393232_0001/
Kill Command = /opt/bigdata/hadoop/bin/mapred job  -kill job_1780558393232_0001
Hadoop job information for Stage-1: number of mappers: 1; number of reducers: 1
2026-06-04 15:34:35,742 Stage-1 map = 0%,  reduce = 0%
2026-06-04 15:34:42,061 Stage-1 map = 100%,  reduce = 0%, Cumulative CPU 3.6 sec
2026-06-04 15:34:46,192 Stage-1 map = 100%,  reduce = 100%, Cumulative CPU 6.02 sec
MapReduce Total cumulative CPU time: 6 seconds 20 msec
Ended Job = job_1780558393232_0001
Launching Job 2 out of 11
Number of reduce tasks determined at compile time: 1
In order to change the average load for a reducer (in bytes):
  set hive.exec.reducers.bytes.per.reducer=<number>
In order to limit the maximum number of reducers:
  set hive.exec.reducers.max=<number>
In order to set a constant number of reducers:
  set mapreduce.job.reduces=<number>
Starting Job = job_1780558393232_0002, Tracking URL = http://LAPTOP-LIN.localdomain:8088/proxy/application_1780558393232_0002/
Kill Command = /opt/bigdata/hadoop/bin/mapred job  -kill job_1780558393232_0002
Hadoop job information for Stage-3: number of mappers: 1; number of reducers: 1
2026-06-04 15:34:59,265 Stage-3 map = 0%,  reduce = 0%
2026-06-04 15:35:04,566 Stage-3 map = 100%,  reduce = 0%, Cumulative CPU 3.89 sec
2026-06-04 15:35:09,732 Stage-3 map = 100%,  reduce = 100%, Cumulative CPU 6.49 sec
MapReduce Total cumulative CPU time: 6 seconds 490 msec
Ended Job = job_1780558393232_0002
Launching Job 3 out of 11
Number of reduce tasks determined at compile time: 1
In order to change the average load for a reducer (in bytes):
  set hive.exec.reducers.bytes.per.reducer=<number>
In order to limit the maximum number of reducers:
  set hive.exec.reducers.max=<number>
In order to set a constant number of reducers:
  set mapreduce.job.reduces=<number>
Starting Job = job_1780558393232_0003, Tracking URL = http://LAPTOP-LIN.localdomain:8088/proxy/application_1780558393232_0003/
Kill Command = /opt/bigdata/hadoop/bin/mapred job  -kill job_1780558393232_0003
Hadoop job information for Stage-4: number of mappers: 1; number of reducers: 1
2026-06-04 15:35:22,992 Stage-4 map = 0%,  reduce = 0%
2026-06-04 15:35:29,195 Stage-4 map = 100%,  reduce = 0%, Cumulative CPU 3.52 sec
2026-06-04 15:35:35,380 Stage-4 map = 100%,  reduce = 100%, Cumulative CPU 6.66 sec
MapReduce Total cumulative CPU time: 6 seconds 660 msec
Ended Job = job_1780558393232_0003
Launching Job 4 out of 11
Number of reduce tasks determined at compile time: 1
In order to change the average load for a reducer (in bytes):
  set hive.exec.reducers.bytes.per.reducer=<number>
In order to limit the maximum number of reducers:
  set hive.exec.reducers.max=<number>
In order to set a constant number of reducers:
  set mapreduce.job.reduces=<number>
Starting Job = job_1780558393232_0004, Tracking URL = http://LAPTOP-LIN.localdomain:8088/proxy/application_1780558393232_0004/
Kill Command = /opt/bigdata/hadoop/bin/mapred job  -kill job_1780558393232_0004
Hadoop job information for Stage-5: number of mappers: 1; number of reducers: 1
2026-06-04 15:35:49,096 Stage-5 map = 0%,  reduce = 0%
2026-06-04 15:35:55,148 Stage-5 map = 100%,  reduce = 0%, Cumulative CPU 4.27 sec
2026-06-04 15:36:00,300 Stage-5 map = 100%,  reduce = 100%, Cumulative CPU 7.03 sec
MapReduce Total cumulative CPU time: 7 seconds 30 msec
Ended Job = job_1780558393232_0004
Launching Job 5 out of 11
Number of reduce tasks determined at compile time: 1
In order to change the average load for a reducer (in bytes):
  set hive.exec.reducers.bytes.per.reducer=<number>
In order to limit the maximum number of reducers:
  set hive.exec.reducers.max=<number>
In order to set a constant number of reducers:
  set mapreduce.job.reduces=<number>
Starting Job = job_1780558393232_0005, Tracking URL = http://LAPTOP-LIN.localdomain:8088/proxy/application_1780558393232_0005/
Kill Command = /opt/bigdata/hadoop/bin/mapred job  -kill job_1780558393232_0005
Hadoop job information for Stage-6: number of mappers: 1; number of reducers: 1
2026-06-04 15:36:13,843 Stage-6 map = 0%,  reduce = 0%
2026-06-04 15:36:20,091 Stage-6 map = 100%,  reduce = 0%, Cumulative CPU 3.36 sec
2026-06-04 15:36:24,072 Stage-6 map = 100%,  reduce = 100%, Cumulative CPU 6.31 sec
MapReduce Total cumulative CPU time: 6 seconds 310 msec
Ended Job = job_1780558393232_0005
Launching Job 6 out of 11
Number of reduce tasks determined at compile time: 1
In order to change the average load for a reducer (in bytes):
  set hive.exec.reducers.bytes.per.reducer=<number>
In order to limit the maximum number of reducers:
  set hive.exec.reducers.max=<number>
In order to set a constant number of reducers:
  set mapreduce.job.reduces=<number>
Starting Job = job_1780558393232_0006, Tracking URL = http://LAPTOP-LIN.localdomain:8088/proxy/application_1780558393232_0006/
Kill Command = /opt/bigdata/hadoop/bin/mapred job  -kill job_1780558393232_0006
Hadoop job information for Stage-7: number of mappers: 1; number of reducers: 1
2026-06-04 15:36:38,390 Stage-7 map = 0%,  reduce = 0%
2026-06-04 15:36:44,581 Stage-7 map = 100%,  reduce = 0%, Cumulative CPU 3.47 sec
2026-06-04 15:36:49,726 Stage-7 map = 100%,  reduce = 100%, Cumulative CPU 5.71 sec
MapReduce Total cumulative CPU time: 5 seconds 710 msec
Ended Job = job_1780558393232_0006
Launching Job 7 out of 11
Number of reduce tasks determined at compile time: 1
In order to change the average load for a reducer (in bytes):
  set hive.exec.reducers.bytes.per.reducer=<number>
In order to limit the maximum number of reducers:
  set hive.exec.reducers.max=<number>
In order to set a constant number of reducers:
  set mapreduce.job.reduces=<number>
Starting Job = job_1780558393232_0007, Tracking URL = http://LAPTOP-LIN.localdomain:8088/proxy/application_1780558393232_0007/
Kill Command = /opt/bigdata/hadoop/bin/mapred job  -kill job_1780558393232_0007
Hadoop job information for Stage-8: number of mappers: 1; number of reducers: 1
2026-06-04 15:37:01,307 Stage-8 map = 0%,  reduce = 0%
2026-06-04 15:37:07,500 Stage-8 map = 100%,  reduce = 0%, Cumulative CPU 3.83 sec
2026-06-04 15:37:13,686 Stage-8 map = 100%,  reduce = 100%, Cumulative CPU 6.26 sec
MapReduce Total cumulative CPU time: 6 seconds 260 msec
Ended Job = job_1780558393232_0007
Launching Job 8 out of 11
Number of reduce tasks determined at compile time: 1
In order to change the average load for a reducer (in bytes):
  set hive.exec.reducers.bytes.per.reducer=<number>
In order to limit the maximum number of reducers:
  set hive.exec.reducers.max=<number>
In order to set a constant number of reducers:
  set mapreduce.job.reduces=<number>
Starting Job = job_1780558393232_0008, Tracking URL = http://LAPTOP-LIN.localdomain:8088/proxy/application_1780558393232_0008/
Kill Command = /opt/bigdata/hadoop/bin/mapred job  -kill job_1780558393232_0008
Hadoop job information for Stage-9: number of mappers: 1; number of reducers: 1
2026-06-04 15:37:26,986 Stage-9 map = 0%,  reduce = 0%
2026-06-04 15:37:33,168 Stage-9 map = 100%,  reduce = 0%, Cumulative CPU 3.33 sec
2026-06-04 15:37:39,353 Stage-9 map = 100%,  reduce = 100%, Cumulative CPU 6.06 sec
MapReduce Total cumulative CPU time: 6 seconds 60 msec
Ended Job = job_1780558393232_0008
Launching Job 9 out of 11
Number of reduce tasks determined at compile time: 1
In order to change the average load for a reducer (in bytes):
  set hive.exec.reducers.bytes.per.reducer=<number>
In order to limit the maximum number of reducers:
  set hive.exec.reducers.max=<number>
In order to set a constant number of reducers:
  set mapreduce.job.reduces=<number>
Starting Job = job_1780558393232_0009, Tracking URL = http://LAPTOP-LIN.localdomain:8088/proxy/application_1780558393232_0009/
Kill Command = /opt/bigdata/hadoop/bin/mapred job  -kill job_1780558393232_0009
Hadoop job information for Stage-10: number of mappers: 1; number of reducers: 1
2026-06-04 15:37:53,646 Stage-10 map = 0%,  reduce = 0%
2026-06-04 15:37:58,614 Stage-10 map = 100%,  reduce = 0%, Cumulative CPU 4.0 sec
2026-06-04 15:38:04,803 Stage-10 map = 100%,  reduce = 100%, Cumulative CPU 6.97 sec
MapReduce Total cumulative CPU time: 6 seconds 970 msec
Ended Job = job_1780558393232_0009
Launching Job 10 out of 11
Number of reduce tasks determined at compile time: 1
In order to change the average load for a reducer (in bytes):
  set hive.exec.reducers.bytes.per.reducer=<number>
In order to limit the maximum number of reducers:
  set hive.exec.reducers.max=<number>
In order to set a constant number of reducers:
  set mapreduce.job.reduces=<number>
Starting Job = job_1780558393232_0010, Tracking URL = http://LAPTOP-LIN.localdomain:8088/proxy/application_1780558393232_0010/
Kill Command = /opt/bigdata/hadoop/bin/mapred job  -kill job_1780558393232_0010
Hadoop job information for Stage-11: number of mappers: 1; number of reducers: 1
2026-06-04 15:38:17,944 Stage-11 map = 0%,  reduce = 0%
2026-06-04 15:38:24,161 Stage-11 map = 100%,  reduce = 0%, Cumulative CPU 4.1 sec
2026-06-04 15:38:29,138 Stage-11 map = 100%,  reduce = 100%, Cumulative CPU 6.76 sec
MapReduce Total cumulative CPU time: 6 seconds 760 msec
Ended Job = job_1780558393232_0010
Launching Job 11 out of 11
Number of reduce tasks is set to 0 since there's no reduce operator
Starting Job = job_1780558393232_0011, Tracking URL = http://LAPTOP-LIN.localdomain:8088/proxy/application_1780558393232_0011/
Kill Command = /opt/bigdata/hadoop/bin/mapred job  -kill job_1780558393232_0011
Hadoop job information for Stage-2: number of mappers: 10; number of reducers: 0
2026-06-04 15:38:43,003 Stage-2 map = 0%,  reduce = 0%
2026-06-04 15:38:52,521 Stage-2 map = 60%,  reduce = 0%, Cumulative CPU 46.36 sec
2026-06-04 15:38:58,647 Stage-2 map = 100%,  reduce = 0%, Cumulative CPU 59.57 sec
MapReduce Total cumulative CPU time: 59 seconds 570 msec
Ended Job = job_1780558393232_0011
MapReduce Jobs Launched: 
Stage-Stage-1: Map: 1  Reduce: 1   Cumulative CPU: 6.02 sec   HDFS Read: 541301 HDFS Write: 135 SUCCESS
Stage-Stage-3: Map: 1  Reduce: 1   Cumulative CPU: 6.49 sec   HDFS Read: 59847 HDFS Write: 133 SUCCESS
Stage-Stage-4: Map: 1  Reduce: 1   Cumulative CPU: 6.66 sec   HDFS Read: 62378 HDFS Write: 128 SUCCESS
Stage-Stage-5: Map: 1  Reduce: 1   Cumulative CPU: 7.03 sec   HDFS Read: 46519 HDFS Write: 135 SUCCESS
Stage-Stage-6: Map: 1  Reduce: 1   Cumulative CPU: 6.31 sec   HDFS Read: 48547 HDFS Write: 137 SUCCESS
Stage-Stage-7: Map: 1  Reduce: 1   Cumulative CPU: 5.71 sec   HDFS Read: 53580 HDFS Write: 133 SUCCESS
Stage-Stage-8: Map: 1  Reduce: 1   Cumulative CPU: 6.26 sec   HDFS Read: 69231 HDFS Write: 135 SUCCESS
Stage-Stage-9: Map: 1  Reduce: 1   Cumulative CPU: 6.06 sec   HDFS Read: 84481 HDFS Write: 141 SUCCESS
Stage-Stage-10: Map: 1  Reduce: 1   Cumulative CPU: 6.97 sec   HDFS Read: 96573 HDFS Write: 144 SUCCESS
Stage-Stage-11: Map: 1  Reduce: 1   Cumulative CPU: 6.76 sec   HDFS Read: 112467 HDFS Write: 147 SUCCESS
Stage-Stage-2: Map: 10   Cumulative CPU: 59.57 sec   HDFS Read: 82538 HDFS Write: 1246 SUCCESS
Total MapReduce CPU Time Spent: 2 minutes 3 seconds 840 msec
OK
spark_ads_route_efficiency_rank	210
spark_ads_area_recommendation	84
dws_area_time_slot_stats	420
dwd_uav_flight_record	248
dwd_delivery_order	7000
dwd_airspace_control	126
dws_route_day_stats	210
dwd_traffic_flow	420
dws_area_day_stats	84
dwd_weather	420
Time taken: 284.64 seconds, Fetched: 10 row(s)
```

## Hive Partition Counts

```text
$ hive -e "
USE low_altitude_logistics;
SELECT 'dwd_delivery_order' AS table_name, COUNT(DISTINCT dt) AS partition_count FROM dwd_delivery_order
UNION ALL SELECT 'dwd_traffic_flow', COUNT(DISTINCT dt) FROM dwd_traffic_flow
UNION ALL SELECT 'dwd_weather', COUNT(DISTINCT dt) FROM dwd_weather
UNION ALL SELECT 'dwd_airspace_control', COUNT(DISTINCT dt) FROM dwd_airspace_control
UNION ALL SELECT 'dwd_uav_flight_record', COUNT(DISTINCT dt) FROM dwd_uav_flight_record
UNION ALL SELECT 'dws_area_day_stats', COUNT(DISTINCT dt) FROM dws_area_day_stats
UNION ALL SELECT 'dws_area_time_slot_stats', COUNT(DISTINCT dt) FROM dws_area_time_slot_stats;
"
SLF4J: Class path contains multiple SLF4J bindings.
SLF4J: Found binding in [jar:file:/opt/bigdata/apache-hive-3.1.3-bin/lib/log4j-slf4j-impl-2.17.1.jar!/org/slf4j/impl/StaticLoggerBinder.class]
SLF4J: Found binding in [jar:file:/opt/bigdata/hadoop-3.3.6/share/hadoop/common/lib/slf4j-reload4j-1.7.36.jar!/org/slf4j/impl/StaticLoggerBinder.class]
SLF4J: See http://www.slf4j.org/codes.html#multiple_bindings for an explanation.
SLF4J: Actual binding is of type [org.apache.logging.slf4j.Log4jLoggerFactory]
Hive Session ID = ee0981ee-338b-4abe-b427-c3c9e3fdb24d

Logging initialized using configuration in jar:file:/opt/bigdata/apache-hive-3.1.3-bin/lib/hive-common-3.1.3.jar!/hive-log4j2.properties Async: true
Hive Session ID = 5f7da098-09aa-4c28-a221-7d6bda4bca44
OK
Time taken: 1.08 seconds
Query ID = lin_20260604153914_4c2d7809-24da-4ae7-a461-ce6b2f3ea81e
Total jobs = 8
Launching Job 1 out of 8
Number of reduce tasks determined at compile time: 1
In order to change the average load for a reducer (in bytes):
  set hive.exec.reducers.bytes.per.reducer=<number>
In order to limit the maximum number of reducers:
  set hive.exec.reducers.max=<number>
In order to set a constant number of reducers:
  set mapreduce.job.reduces=<number>
Starting Job = job_1780558393232_0012, Tracking URL = http://LAPTOP-LIN.localdomain:8088/proxy/application_1780558393232_0012/
Kill Command = /opt/bigdata/hadoop/bin/mapred job  -kill job_1780558393232_0012
Hadoop job information for Stage-1: number of mappers: 1; number of reducers: 1
2026-06-04 15:39:28,591 Stage-1 map = 0%,  reduce = 0%
2026-06-04 15:39:34,772 Stage-1 map = 100%,  reduce = 0%, Cumulative CPU 7.19 sec
2026-06-04 15:39:38,923 Stage-1 map = 100%,  reduce = 100%, Cumulative CPU 7.19 sec
MapReduce Total cumulative CPU time: 9 seconds 390 msec
Ended Job = job_1780558393232_0012
Launching Job 2 out of 8
Number of reduce tasks determined at compile time: 1
In order to change the average load for a reducer (in bytes):
  set hive.exec.reducers.bytes.per.reducer=<number>
In order to limit the maximum number of reducers:
  set hive.exec.reducers.max=<number>
In order to set a constant number of reducers:
  set mapreduce.job.reduces=<number>
Starting Job = job_1780558393232_0013, Tracking URL = http://LAPTOP-LIN.localdomain:8088/proxy/application_1780558393232_0013/
Kill Command = /opt/bigdata/hadoop/bin/mapred job  -kill job_1780558393232_0013
Hadoop job information for Stage-3: number of mappers: 1; number of reducers: 1
2026-06-04 15:39:53,107 Stage-3 map = 0%,  reduce = 0%
2026-06-04 15:39:59,298 Stage-3 map = 100%,  reduce = 0%, Cumulative CPU 6.14 sec
2026-06-04 15:40:03,236 Stage-3 map = 100%,  reduce = 100%, Cumulative CPU 8.5 sec
MapReduce Total cumulative CPU time: 8 seconds 500 msec
Ended Job = job_1780558393232_0013
Launching Job 3 out of 8
Number of reduce tasks determined at compile time: 1
In order to change the average load for a reducer (in bytes):
  set hive.exec.reducers.bytes.per.reducer=<number>
In order to limit the maximum number of reducers:
  set hive.exec.reducers.max=<number>
In order to set a constant number of reducers:
  set mapreduce.job.reduces=<number>
Starting Job = job_1780558393232_0014, Tracking URL = http://LAPTOP-LIN.localdomain:8088/proxy/application_1780558393232_0014/
Kill Command = /opt/bigdata/hadoop/bin/mapred job  -kill job_1780558393232_0014
Hadoop job information for Stage-4: number of mappers: 1; number of reducers: 1
2026-06-04 15:40:16,866 Stage-4 map = 0%,  reduce = 0%
2026-06-04 15:40:23,055 Stage-4 map = 100%,  reduce = 0%, Cumulative CPU 3.53 sec
2026-06-04 15:40:30,296 Stage-4 map = 100%,  reduce = 100%, Cumulative CPU 6.03 sec
MapReduce Total cumulative CPU time: 6 seconds 30 msec
Ended Job = job_1780558393232_0014
Launching Job 4 out of 8
Number of reduce tasks determined at compile time: 1
In order to change the average load for a reducer (in bytes):
  set hive.exec.reducers.bytes.per.reducer=<number>
In order to limit the maximum number of reducers:
  set hive.exec.reducers.max=<number>
In order to set a constant number of reducers:
  set mapreduce.job.reduces=<number>
Starting Job = job_1780558393232_0015, Tracking URL = http://LAPTOP-LIN.localdomain:8088/proxy/application_1780558393232_0015/
Kill Command = /opt/bigdata/hadoop/bin/mapred job  -kill job_1780558393232_0015
Hadoop job information for Stage-5: number of mappers: 1; number of reducers: 1
2026-06-04 15:40:42,324 Stage-5 map = 0%,  reduce = 0%
2026-06-04 15:40:48,519 Stage-5 map = 100%,  reduce = 0%, Cumulative CPU 7.34 sec
2026-06-04 15:40:54,713 Stage-5 map = 100%,  reduce = 100%, Cumulative CPU 9.46 sec
MapReduce Total cumulative CPU time: 9 seconds 460 msec
Ended Job = job_1780558393232_0015
Launching Job 5 out of 8
Number of reduce tasks determined at compile time: 1
In order to change the average load for a reducer (in bytes):
  set hive.exec.reducers.bytes.per.reducer=<number>
In order to limit the maximum number of reducers:
  set hive.exec.reducers.max=<number>
In order to set a constant number of reducers:
  set mapreduce.job.reduces=<number>
Starting Job = job_1780558393232_0016, Tracking URL = http://LAPTOP-LIN.localdomain:8088/proxy/application_1780558393232_0016/
Kill Command = /opt/bigdata/hadoop/bin/mapred job  -kill job_1780558393232_0016
Hadoop job information for Stage-6: number of mappers: 1; number of reducers: 1
2026-06-04 15:41:07,510 Stage-6 map = 0%,  reduce = 0%
2026-06-04 15:41:13,685 Stage-6 map = 100%,  reduce = 0%, Cumulative CPU 3.6 sec
2026-06-04 15:41:18,073 Stage-6 map = 100%,  reduce = 100%, Cumulative CPU 6.21 sec
MapReduce Total cumulative CPU time: 6 seconds 210 msec
Ended Job = job_1780558393232_0016
Launching Job 6 out of 8
Number of reduce tasks determined at compile time: 1
In order to change the average load for a reducer (in bytes):
  set hive.exec.reducers.bytes.per.reducer=<number>
In order to limit the maximum number of reducers:
  set hive.exec.reducers.max=<number>
In order to set a constant number of reducers:
  set mapreduce.job.reduces=<number>
Starting Job = job_1780558393232_0017, Tracking URL = http://LAPTOP-LIN.localdomain:8088/proxy/application_1780558393232_0017/
Kill Command = /opt/bigdata/hadoop/bin/mapred job  -kill job_1780558393232_0017
Hadoop job information for Stage-7: number of mappers: 1; number of reducers: 1
2026-06-04 15:41:31,131 Stage-7 map = 0%,  reduce = 0%
2026-06-04 15:41:38,386 Stage-7 map = 100%,  reduce = 0%, Cumulative CPU 8.74 sec
2026-06-04 15:41:43,534 Stage-7 map = 100%,  reduce = 100%, Cumulative CPU 11.46 sec
MapReduce Total cumulative CPU time: 11 seconds 460 msec
Ended Job = job_1780558393232_0017
Launching Job 7 out of 8
Number of reduce tasks determined at compile time: 1
In order to change the average load for a reducer (in bytes):
  set hive.exec.reducers.bytes.per.reducer=<number>
In order to limit the maximum number of reducers:
  set hive.exec.reducers.max=<number>
In order to set a constant number of reducers:
  set mapreduce.job.reduces=<number>
Starting Job = job_1780558393232_0018, Tracking URL = http://LAPTOP-LIN.localdomain:8088/proxy/application_1780558393232_0018/
Kill Command = /opt/bigdata/hadoop/bin/mapred job  -kill job_1780558393232_0018
Hadoop job information for Stage-8: number of mappers: 1; number of reducers: 1
2026-06-04 15:41:57,089 Stage-8 map = 0%,  reduce = 0%
2026-06-04 15:42:04,328 Stage-8 map = 100%,  reduce = 0%, Cumulative CPU 8.11 sec
2026-06-04 15:42:10,552 Stage-8 map = 100%,  reduce = 100%, Cumulative CPU 10.54 sec
MapReduce Total cumulative CPU time: 10 seconds 540 msec
Ended Job = job_1780558393232_0018
Launching Job 8 out of 8
Number of reduce tasks is set to 0 since there's no reduce operator
Starting Job = job_1780558393232_0019, Tracking URL = http://LAPTOP-LIN.localdomain:8088/proxy/application_1780558393232_0019/
Kill Command = /opt/bigdata/hadoop/bin/mapred job  -kill job_1780558393232_0019
Hadoop job information for Stage-2: number of mappers: 7; number of reducers: 0
2026-06-04 15:42:24,537 Stage-2 map = 0%,  reduce = 0%
2026-06-04 15:42:34,225 Stage-2 map = 86%,  reduce = 0%, Cumulative CPU 39.42 sec
2026-06-04 15:42:39,388 Stage-2 map = 100%,  reduce = 0%, Cumulative CPU 41.51 sec
MapReduce Total cumulative CPU time: 41 seconds 510 msec
Ended Job = job_1780558393232_0019
MapReduce Jobs Launched: 
Stage-Stage-1: Map: 1  Reduce: 1   Cumulative CPU: 9.39 sec   HDFS Read: 536700 HDFS Write: 133 SUCCESS
Stage-Stage-3: Map: 1  Reduce: 1   Cumulative CPU: 8.5 sec   HDFS Read: 55521 HDFS Write: 131 SUCCESS
Stage-Stage-4: Map: 1  Reduce: 1   Cumulative CPU: 6.03 sec   HDFS Read: 57981 HDFS Write: 126 SUCCESS
Stage-Stage-5: Map: 1  Reduce: 1   Cumulative CPU: 9.46 sec   HDFS Read: 42258 HDFS Write: 135 SUCCESS
Stage-Stage-6: Map: 1  Reduce: 1   Cumulative CPU: 6.21 sec   HDFS Read: 44211 HDFS Write: 136 SUCCESS
Stage-Stage-7: Map: 1  Reduce: 1   Cumulative CPU: 11.46 sec   HDFS Read: 49198 HDFS Write: 133 SUCCESS
Stage-Stage-8: Map: 1  Reduce: 1   Cumulative CPU: 10.54 sec   HDFS Read: 79883 HDFS Write: 139 SUCCESS
Stage-Stage-2: Map: 7   Cumulative CPU: 41.51 sec   HDFS Read: 45572 HDFS Write: 842 SUCCESS
Total MapReduce CPU Time Spent: 1 minutes 43 seconds 100 msec
OK
dws_area_time_slot_stats	7
dwd_uav_flight_record	2
dwd_airspace_control	7
dwd_delivery_order	7
dws_area_day_stats	7
dwd_traffic_flow	7
dwd_weather	7
Time taken: 205.579 seconds, Fetched: 7 row(s)
```

## Hive Storage Format Sample

```text
$ hive -e "
USE low_altitude_logistics;
DESCRIBE FORMATTED dwd_delivery_order;
DESCRIBE FORMATTED dws_area_day_stats;
DESCRIBE FORMATTED spark_ads_area_recommendation;
"
SLF4J: Class path contains multiple SLF4J bindings.
SLF4J: Found binding in [jar:file:/opt/bigdata/apache-hive-3.1.3-bin/lib/log4j-slf4j-impl-2.17.1.jar!/org/slf4j/impl/StaticLoggerBinder.class]
SLF4J: Found binding in [jar:file:/opt/bigdata/hadoop-3.3.6/share/hadoop/common/lib/slf4j-reload4j-1.7.36.jar!/org/slf4j/impl/StaticLoggerBinder.class]
SLF4J: See http://www.slf4j.org/codes.html#multiple_bindings for an explanation.
SLF4J: Actual binding is of type [org.apache.logging.slf4j.Log4jLoggerFactory]
Hive Session ID = 1edcb643-a3c1-40a2-bf3a-4a9cf442d452

Logging initialized using configuration in jar:file:/opt/bigdata/apache-hive-3.1.3-bin/lib/hive-common-3.1.3.jar!/hive-log4j2.properties Async: true
Hive Session ID = 841861a6-b62b-460e-abb8-053368171285
OK
Time taken: 1.002 seconds
OK
# col_name            	data_type           	comment             
order_id            	string              	                    
start_area_id       	string              	                    
end_area_id         	string              	                    
route_id            	string              	                    
order_time          	string              	                    
time_slot           	string              	                    
goods_type          	string              	                    
weight_kg           	double              	                    
priority_level      	int                 	                    
ground_distance_km  	double              	                    
ground_estimated_time_min	double              	                    
uav_estimated_time_min	double              	                    
uav_available       	int                 	                    
order_status        	string              	                    
	 	 
# Partition Information	 	 
# col_name            	data_type           	comment             
dt                  	string              	                    
	 	 
# Detailed Table Information	 	 
Database:           	low_altitude_logistics	 
OwnerType:          	USER                	 
Owner:              	lin                 	 
CreateTime:         	Wed Jun 03 09:50:53 CST 2026	 
LastAccessTime:     	UNKNOWN             	 
Retention:          	0                   	 
Location:           	hdfs://localhost:9000/user/hive/warehouse/low_altitude_logistics.db/dwd_delivery_order	 
Table Type:         	MANAGED_TABLE       	 
Table Parameters:	 	 
	COLUMN_STATS_ACCURATE	{\"BASIC_STATS\":\"true\"}
	bucketing_version   	2                   
	numFiles            	7                   
	numPartitions       	7                   
	numRows             	7000                
	rawDataSize         	98000               
	totalSize           	508936              
	transient_lastDdlTime	1780451453          
	 	 
# Storage Information	 	 
SerDe Library:      	org.apache.hadoop.hive.ql.io.parquet.serde.ParquetHiveSerDe	 
InputFormat:        	org.apache.hadoop.hive.ql.io.parquet.MapredParquetInputFormat	 
OutputFormat:       	org.apache.hadoop.hive.ql.io.parquet.MapredParquetOutputFormat	 
Compressed:         	No                  	 
Num Buckets:        	-1                  	 
Bucket Columns:     	[]                  	 
Sort Columns:       	[]                  	 
Storage Desc Params:	 	 
	serialization.format	1                   
Time taken: 0.967 seconds, Fetched: 49 row(s)
OK
# col_name            	data_type           	comment             
area_id             	string              	                    
area_name           	string              	                    
area_type           	string              	                    
order_count         	bigint              	                    
uav_available_order_count	bigint              	                    
avg_ground_time_min 	double              	                    
avg_uav_time_min    	double              	                    
avg_saved_time_min  	double              	                    
avg_congestion_index	double              	                    
avg_speed           	double              	                    
avg_weather_risk_level	double              	                    
	 	 
# Partition Information	 	 
# col_name            	data_type           	comment             
dt                  	string              	                    
	 	 
# Detailed Table Information	 	 
Database:           	low_altitude_logistics	 
OwnerType:          	USER                	 
Owner:              	lin                 	 
CreateTime:         	Wed Jun 03 10:22:19 CST 2026	 
LastAccessTime:     	UNKNOWN             	 
Retention:          	0                   	 
Location:           	hdfs://localhost:9000/user/hive/warehouse/low_altitude_logistics.db/dws_area_day_stats	 
Table Type:         	MANAGED_TABLE       	 
Table Parameters:	 	 
	COLUMN_STATS_ACCURATE	{\"BASIC_STATS\":\"true\"}
	bucketing_version   	2                   
	numFiles            	7                   
	numPartitions       	7                   
	numRows             	84                  
	rawDataSize         	924                 
	totalSize           	23951               
	transient_lastDdlTime	1780453339          
	 	 
# Storage Information	 	 
SerDe Library:      	org.apache.hadoop.hive.ql.io.parquet.serde.ParquetHiveSerDe	 
InputFormat:        	org.apache.hadoop.hive.ql.io.parquet.MapredParquetInputFormat	 
OutputFormat:       	org.apache.hadoop.hive.ql.io.parquet.MapredParquetOutputFormat	 
Compressed:         	No                  	 
Num Buckets:        	-1                  	 
Bucket Columns:     	[]                  	 
Sort Columns:       	[]                  	 
Storage Desc Params:	 	 
	serialization.format	1                   
Time taken: 0.242 seconds, Fetched: 46 row(s)
OK
# col_name            	data_type           	comment             
area_id             	string              	                    
area_name           	string              	                    
area_type           	string              	                    
order_count         	bigint              	                    
uav_available_order_count	bigint              	                    
uav_available_ratio 	double              	                    
avg_congestion_index	double              	                    
avg_saved_time_min  	double              	                    
traffic_pressure_score	double              	                    
uav_efficiency_score	double              	                    
weather_safety_score	double              	                    
route_stability_score	double              	                    
airspace_control_count	bigint              	                    
airspace_forbidden_count	bigint              	                    
airspace_control_pressure_score	double              	                    
airspace_safety_score	double              	                    
area_recommend_score	double              	                    
recommend_level     	string              	                    
	 	 
# Partition Information	 	 
# col_name            	data_type           	comment             
dt                  	string              	                    
	 	 
# Detailed Table Information	 	 
Database:           	low_altitude_logistics	 
OwnerType:          	USER                	 
Owner:              	lin                 	 
CreateTime:         	Wed Jun 03 11:43:19 CST 2026	 
LastAccessTime:     	UNKNOWN             	 
Retention:          	0                   	 
Location:           	hdfs://localhost:9000/user/hive/warehouse/low_altitude_logistics.db/spark_ads_area_recommendation	 
Table Type:         	MANAGED_TABLE       	 
Table Parameters:	 	 
	numFiles            	7                   
	numPartitions       	7                   
	numRows             	0                   
	rawDataSize         	0                   
	spark.sql.create.version	3.5.6               
	spark.sql.partitionProvider	catalog             
	spark.sql.sources.provider	parquet             
	spark.sql.sources.schema	{\"type\":\"struct\",\"fields\":[{\"name\":\"area_id\",\"type\":\"string\",\"nullable\":true,\"metadata\":{}},{\"name\":\"area_name\",\"type\":\"string\",\"nullable\":true,\"metadata\":{}},{\"name\":\"area_type\",\"type\":\"string\",\"nullable\":true,\"metadata\":{}},{\"name\":\"order_count\",\"type\":\"long\",\"nullable\":true,\"metadata\":{}},{\"name\":\"uav_available_order_count\",\"type\":\"long\",\"nullable\":true,\"metadata\":{}},{\"name\":\"uav_available_ratio\",\"type\":\"double\",\"nullable\":true,\"metadata\":{}},{\"name\":\"avg_congestion_index\",\"type\":\"double\",\"nullable\":true,\"metadata\":{}},{\"name\":\"avg_saved_time_min\",\"type\":\"double\",\"nullable\":true,\"metadata\":{}},{\"name\":\"traffic_pressure_score\",\"type\":\"double\",\"nullable\":true,\"metadata\":{}},{\"name\":\"uav_efficiency_score\",\"type\":\"double\",\"nullable\":true,\"metadata\":{}},{\"name\":\"weather_safety_score\",\"type\":\"double\",\"nullable\":true,\"metadata\":{}},{\"name\":\"route_stability_score\",\"type\":\"double\",\"nullable\":true,\"metadata\":{}},{\"name\":\"airspace_control_count\",\"type\":\"long\",\"nullable\":true,\"metadata\":{}},{\"name\":\"airspace_forbidden_count\",\"type\":\"long\",\"nullable\":true,\"metadata\":{}},{\"name\":\"airspace_control_pressure_score\",\"type\":\"double\",\"nullable\":true,\"metadata\":{}},{\"name\":\"airspace_safety_score\",\"type\":\"double\",\"nullable\":true,\"metadata\":{}},{\"name\":\"area_recommend_score\",\"type\":\"double\",\"nullable\":true,\"metadata\":{}},{\"name\":\"recommend_level\",\"type\":\"string\",\"nullable\":true,\"metadata\":{}},{\"name\":\"dt\",\"type\":\"string\",\"nullable\":true,\"metadata\":{}}]}
	spark.sql.sources.schema.numPartCols	1                   
	spark.sql.sources.schema.partCol.0	dt                  
	totalSize           	49236               
	transient_lastDdlTime	1780458200          
	 	 
# Storage Information	 	 
SerDe Library:      	org.apache.hadoop.hive.ql.io.parquet.serde.ParquetHiveSerDe	 
InputFormat:        	org.apache.hadoop.hive.ql.io.parquet.MapredParquetInputFormat	 
OutputFormat:       	org.apache.hadoop.hive.ql.io.parquet.MapredParquetOutputFormat	 
Compressed:         	No                  	 
Num Buckets:        	-1                  	 
Bucket Columns:     	[]                  	 
Sort Columns:       	[]                  	 
Storage Desc Params:	 	 
	path                	hdfs://localhost:9000/user/hive/warehouse/low_altitude_logistics.db/spark_ads_area_recommendation
	serialization.format	1                   
Time taken: 0.214 seconds, Fetched: 58 row(s)
```

## MySQL Result Row Counts

```text
$ mysql -e "
SELECT 'area_recommendation' AS table_name, COUNT(*) AS row_count FROM area_recommendation
UNION ALL SELECT 'area_overall_recommendation', COUNT(*) FROM area_overall_recommendation
UNION ALL SELECT 'area_time_slot_recommendation', COUNT(*) FROM area_time_slot_recommendation
UNION ALL SELECT 'route_efficiency_rank', COUNT(*) FROM route_efficiency_rank
UNION ALL SELECT 'map_area_node', COUNT(*) FROM map_area_node
UNION ALL SELECT 'map_route_edge', COUNT(*) FROM map_route_edge;
"
mysql: [Warning] Using a password on the command line interface can be insecure.
table_name	row_count
area_recommendation	84
area_overall_recommendation	12
area_time_slot_recommendation	420
route_efficiency_rank	210
map_area_node	12
map_route_edge	30
```

## YARN Applications

```text
$ yarn application -list
2026-06-04 15:42:55,594 INFO client.DefaultNoHARMFailoverProxyProvider: Connecting to ResourceManager at localhost/127.0.0.1:8032
Total number of applications (application-types: [], states: [SUBMITTED, ACCEPTED, RUNNING] and tags: []):0
                Application-Id	    Application-Name	    Application-Type	      User	     Queue	             State	       Final-State	       Progress	                       Tracking-URL
```

## Recommended Interpretation

- If row counts are small, keep Spark resources conservative: `SPARK_NUM_EXECUTORS=1`, `SPARK_EXECUTOR_MEMORY=1g`, `SPARK_SQL_SHUFFLE_PARTITIONS=4..8`.
- If HDFS file counts grow quickly, prioritize partition pruning, file compaction, and avoiding tiny files.
- If Spark stages spend most time in shuffle, reduce unnecessary joins or tune `SPARK_SQL_SHUFFLE_PARTITIONS`.
- If MySQL sync is slow, check ADS row counts first, then consider batch size and indexes.
