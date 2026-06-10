USE low_altitude_logistics;

SELECT 'ods_airspace_control' AS table_name, COUNT(*) AS row_count
FROM ods_airspace_control;

SELECT 'dwd_airspace_control' AS table_name, COUNT(*) AS row_count
FROM dwd_airspace_control;

SELECT 'dws_airspace_control_day_stats' AS table_name, COUNT(*) AS row_count
FROM dws_airspace_control_day_stats;

SELECT
    dt,
    COUNT(*) AS area_count,
    SUM(control_count) AS total_control_count,
    SUM(limited_count) AS total_limited_count,
    SUM(forbidden_count) AS total_forbidden_count,
    SUM(temporary_count) AS total_temporary_count,
    ROUND(AVG(avg_impact_level), 4) AS avg_area_impact_level,
    ROUND(MAX(control_pressure_score), 4) AS max_control_pressure_score
FROM dws_airspace_control_day_stats
GROUP BY dt
ORDER BY dt;

SELECT
    area_id,
    area_name,
    area_type,
    dt,
    control_count,
    limited_count,
    forbidden_count,
    temporary_count,
    ROUND(avg_impact_level, 4) AS avg_impact_level,
    max_impact_level,
    ROUND(control_pressure_score, 4) AS control_pressure_score
FROM dws_airspace_control_day_stats
ORDER BY dt, control_pressure_score DESC, control_count DESC
LIMIT 30;

SELECT
    table_name,
    dt,
    rule_code,
    abnormal_count,
    abnormal_rate,
    severity
FROM dwd_data_quality_report
WHERE table_name IN ('ods_airspace_control', 'dwd_airspace_control')
ORDER BY dt, table_name, rule_code;
