USE low_altitude_logistics;

SET parquet.compression=SNAPPY;

DROP TABLE IF EXISTS dwd_data_quality_summary;
CREATE TABLE dwd_data_quality_summary (
    layer_name STRING,
    table_name STRING,
    dt STRING,
    rule_count BIGINT,
    abnormal_rule_count BIGINT,
    high_abnormal_rule_count BIGINT,
    total_abnormal_count BIGINT,
    max_abnormal_rate DOUBLE,
    quality_status STRING,
    report_time STRING
)
STORED AS PARQUET;

INSERT OVERWRITE TABLE dwd_data_quality_summary
SELECT
    layer_name,
    table_name,
    dt,
    COUNT(rule_code) AS rule_count,
    SUM(CASE WHEN abnormal_count > 0 THEN 1 ELSE 0 END) AS abnormal_rule_count,
    SUM(CASE WHEN severity = 'high' AND abnormal_count > 0 THEN 1 ELSE 0 END) AS high_abnormal_rule_count,
    SUM(abnormal_count) AS total_abnormal_count,
    ROUND(MAX(abnormal_rate), 4) AS max_abnormal_rate,
    CASE
        WHEN SUM(CASE WHEN severity = 'high' AND abnormal_count > 0 THEN 1 ELSE 0 END) > 0 THEN 'blocked'
        WHEN SUM(CASE WHEN abnormal_count > 0 THEN 1 ELSE 0 END) > 0 THEN 'warning'
        ELSE 'passed'
    END AS quality_status,
    CAST(current_timestamp() AS STRING) AS report_time
FROM dwd_data_quality_report
GROUP BY layer_name, table_name, dt;

SELECT
    layer_name,
    table_name,
    dt,
    rule_count,
    abnormal_rule_count,
    high_abnormal_rule_count,
    total_abnormal_count,
    max_abnormal_rate,
    quality_status
FROM dwd_data_quality_summary
ORDER BY table_name, dt;
