USE low_altitude_logistics;

SELECT 'dwd_data_quality_report' AS table_name, COUNT(*) AS row_count
FROM dwd_data_quality_report;

SELECT 'dwd_data_quality_summary' AS table_name, COUNT(*) AS row_count
FROM dwd_data_quality_summary;

SELECT
    layer_name,
    table_name,
    dt,
    quality_status,
    rule_count,
    abnormal_rule_count,
    high_abnormal_rule_count,
    total_abnormal_count,
    max_abnormal_rate
FROM dwd_data_quality_summary
ORDER BY
    CASE quality_status WHEN 'blocked' THEN 1 WHEN 'warning' THEN 2 ELSE 3 END,
    table_name,
    dt
LIMIT 50;

SELECT
    table_name,
    dt,
    rule_code,
    abnormal_count,
    abnormal_rate,
    severity
FROM dwd_data_quality_report
WHERE abnormal_count > 0
ORDER BY
    CASE severity WHEN 'high' THEN 1 WHEN 'medium' THEN 2 ELSE 3 END,
    abnormal_rate DESC,
    abnormal_count DESC
LIMIT 50;

SELECT
    table_name,
    rule_code,
    COUNT(*) AS partition_count,
    SUM(abnormal_count) AS total_abnormal_count,
    ROUND(MAX(abnormal_rate), 4) AS max_abnormal_rate
FROM dwd_data_quality_report
WHERE rule_code LIKE '%DUPLICATE_KEY'
   OR rule_code LIKE '%TIME_FORMAT'
   OR rule_code LIKE '%DT_CONSISTENCY'
GROUP BY table_name, rule_code
ORDER BY table_name, rule_code;
