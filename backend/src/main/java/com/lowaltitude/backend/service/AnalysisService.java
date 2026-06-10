package com.lowaltitude.backend.service;

import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;

import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

@Service
public class AnalysisService {
    private final JdbcTemplate jdbcTemplate;

    public AnalysisService(JdbcTemplate jdbcTemplate) {
        this.jdbcTemplate = jdbcTemplate;
    }

    public Map<String, Object> health() {
        Map<String, Object> result = new HashMap<>();
        Integer dbValue = jdbcTemplate.queryForObject("SELECT 1", Integer.class);
        result.put("status", "ok");
        result.put("database", dbValue != null && dbValue == 1 ? "ok" : "unknown");
        result.put("time", LocalDateTime.now().toString());
        return result;
    }

    public Map<String, Object> overview(String dt) {
        String targetDt = resolveDt(dt);
        Map<String, Object> result = new HashMap<>();
        result.put("dt", targetDt);
        result.put("area_count", queryLong("SELECT COUNT(*) FROM area_recommendation WHERE dt = ?", targetDt));
        result.put("total_order_count", queryLong("SELECT COALESCE(SUM(order_count), 0) FROM area_recommendation WHERE dt = ?", targetDt));
        result.put("uav_available_order_count", queryLong("SELECT COALESCE(SUM(uav_available_order_count), 0) FROM area_recommendation WHERE dt = ?", targetDt));
        result.put("avg_recommend_score", queryDouble("SELECT COALESCE(AVG(area_recommend_score), 0) FROM area_recommendation WHERE dt = ?", targetDt));
        result.put("avg_saved_time_min", queryDouble("SELECT COALESCE(AVG(avg_saved_time_min), 0) FROM area_recommendation WHERE dt = ?", targetDt));
        result.put("avg_congestion_index", queryDouble("SELECT COALESCE(AVG(avg_congestion_index), 0) FROM area_recommendation WHERE dt = ?", targetDt));
        result.put("top_area", queryOne(
                "SELECT area_id, area_name, area_recommend_score, recommend_level FROM area_recommendation WHERE dt = ? ORDER BY area_recommend_score DESC LIMIT 1",
                targetDt
        ));
        return result;
    }

    public List<Map<String, Object>> areaRecommendation(String dt, int limit) {
        return queryList(
                "SELECT dt, area_id, area_name, area_type, order_count, uav_available_order_count, uav_available_ratio, avg_congestion_index, avg_saved_time_min, traffic_pressure_score, uav_efficiency_score, weather_safety_score, route_stability_score, airspace_control_count, airspace_forbidden_count, airspace_control_pressure_score, airspace_safety_score, area_recommend_score, recommend_level " +
                        "FROM area_recommendation WHERE dt = ? ORDER BY area_recommend_score DESC LIMIT ?",
                resolveDt(dt),
                normalizeLimit(limit)
        );
    }

    public List<Map<String, Object>> areaOverallRecommendation(int limit) {
        return queryList(
                "SELECT area_id, area_name, area_type, start_dt, end_dt, day_count, total_order_count, total_uav_available_order_count, overall_uav_available_ratio, avg_congestion_index, avg_saved_time_min, avg_traffic_pressure_score, avg_uav_efficiency_score, avg_weather_safety_score, avg_route_stability_score, total_airspace_control_count, total_airspace_forbidden_count, avg_airspace_control_pressure_score, avg_airspace_safety_score, overall_recommend_score, overall_recommend_level " +
                        "FROM area_overall_recommendation ORDER BY overall_recommend_score DESC LIMIT ?",
                normalizeLimit(limit)
        );
    }

    public List<Map<String, Object>> areaTimeSlotRecommendation(String dt, String timeSlot, int limit) {
        StringBuilder sql = new StringBuilder(
                "SELECT dt, area_id, area_name, area_type, time_slot, order_count, uav_available_order_count, uav_available_ratio, avg_congestion_index, avg_saved_time_min, traffic_pressure_score, uav_efficiency_score, weather_safety_score, route_stability_score, airspace_control_count, airspace_forbidden_count, airspace_control_pressure_score, airspace_safety_score, time_slot_recommend_score, time_slot_recommend_level " +
                        "FROM area_time_slot_recommendation WHERE dt = ?"
        );
        List<Object> args = new ArrayList<>();
        args.add(resolveDt(dt));
        if (timeSlot != null && !timeSlot.trim().isEmpty()) {
            sql.append(" AND time_slot = ?");
            args.add(timeSlot.trim());
        }
        sql.append(" ORDER BY time_slot_recommend_score DESC LIMIT ?");
        args.add(normalizeLimit(limit));
        return queryList(sql.toString(), args.toArray());
    }

    public List<Map<String, Object>> routeEfficiency(String dt, int limit) {
        return queryList(
                "SELECT dt, route_id, start_area_name, end_area_name, flight_distance_km, avg_flight_time_min, success_rate, risk_level, route_order_count, flight_count, successful_flight_count, failed_flight_count, metric_source, success_score, risk_safety_score, time_efficiency_score, flight_activity_score, data_confidence_score, route_stability_score, route_recommend_score, route_recommend_level " +
                        "FROM route_efficiency_rank WHERE dt = ? ORDER BY route_recommend_score DESC, route_order_count DESC LIMIT ?",
                resolveDt(dt),
                normalizeLimit(limit)
        );
    }

    public List<Map<String, Object>> deliveryCompare(String dt, int limit) {
        return queryList(
                "SELECT dt, area_id, area_name, avg_ground_time_min, avg_uav_time_min, avg_saved_time_min, uav_available_ratio " +
                        "FROM delivery_mode_compare WHERE dt = ? ORDER BY avg_saved_time_min DESC LIMIT ?",
                resolveDt(dt),
                normalizeLimit(limit)
        );
    }

    public List<Map<String, Object>> trafficPressure(String dt, int limit) {
        return queryList(
                "SELECT dt, area_id, area_name, avg_congestion_index, traffic_pressure_score, airspace_control_pressure_score, airspace_safety_score, order_count, area_recommend_score, recommend_level " +
                        "FROM area_recommendation WHERE dt = ? ORDER BY avg_congestion_index DESC LIMIT ?",
                resolveDt(dt),
                normalizeLimit(limit)
        );
    }

    public List<Map<String, Object>> mapAreas(String dt, String mode) {
        if ("overall".equalsIgnoreCase(mode)) {
            return queryList(
                    "SELECT n.area_id, n.area_name, n.district_name, n.area_type, n.center_lng, n.center_lat, n.population_level, n.logistics_demand_level, " +
                            "o.start_dt, o.end_dt, o.day_count, o.total_order_count AS order_count, o.total_uav_available_order_count AS uav_available_order_count, " +
                            "o.overall_uav_available_ratio AS uav_available_ratio, o.avg_congestion_index, o.avg_saved_time_min, " +
                            "o.avg_airspace_control_pressure_score AS airspace_control_pressure_score, o.avg_airspace_safety_score AS airspace_safety_score, " +
                            "o.overall_recommend_score AS recommend_score, o.overall_recommend_level AS recommend_level " +
                            "FROM map_area_node n LEFT JOIN area_overall_recommendation o ON n.area_id = o.area_id " +
                            "ORDER BY COALESCE(recommend_score, 0) DESC"
            );
        }
        String targetDt = resolveDt(dt);
        return queryList(
                "SELECT n.area_id, n.area_name, n.district_name, n.area_type, n.center_lng, n.center_lat, n.population_level, n.logistics_demand_level, " +
                        "r.dt, r.order_count, r.uav_available_order_count, r.uav_available_ratio, r.avg_congestion_index, r.avg_saved_time_min, " +
                        "r.airspace_control_pressure_score, r.airspace_safety_score, r.area_recommend_score AS recommend_score, r.recommend_level " +
                        "FROM map_area_node n LEFT JOIN area_recommendation r ON n.area_id = r.area_id AND r.dt = ? " +
                        "ORDER BY COALESCE(recommend_score, 0) DESC",
                targetDt
        );
    }

    public List<Map<String, Object>> mapRoutes(String dt, String status) {
        String targetDt = resolveDt(dt);
        StringBuilder sql = new StringBuilder(
                "SELECT r.route_id, r.start_area_id, r.end_area_id, sa.area_name AS start_area_name, ea.area_name AS end_area_name, " +
                        "sa.center_lng AS start_lng, sa.center_lat AS start_lat, ea.center_lng AS end_lng, ea.center_lat AS end_lat, " +
                        "r.flight_distance_km, COALESCE(e.avg_flight_time_min, r.avg_flight_time_min) AS avg_flight_time_min, " +
                        "COALESCE(e.success_rate, r.success_rate) AS success_rate, r.risk_level, r.route_status, " +
                        "COALESCE(e.flight_count, 0) AS flight_count, COALESCE(e.metric_source, 'route_static_fallback') AS metric_source, " +
                        "COALESCE(e.route_recommend_score, 0) AS route_recommend_score, COALESCE(e.route_recommend_level, '-') AS route_recommend_level " +
                        "FROM map_route_edge r " +
                        "JOIN map_area_node sa ON r.start_area_id = sa.area_id " +
                        "JOIN map_area_node ea ON r.end_area_id = ea.area_id " +
                        "LEFT JOIN route_efficiency_rank e ON r.route_id = e.route_id AND e.dt = ?"
        );
        List<Object> args = new ArrayList<>();
        args.add(targetDt);
        if (status != null && !status.trim().isEmpty()) {
            sql.append(" WHERE r.route_status = ?");
            args.add(status.trim());
        }
        sql.append(" ORDER BY route_recommend_score DESC, r.risk_level ASC");
        return queryList(sql.toString(), args.toArray());
    }

    private String resolveDt(String dt) {
        if (dt != null && !dt.trim().isEmpty()) {
            return dt.trim();
        }
        String latestDt = jdbcTemplate.queryForObject("SELECT MAX(dt) FROM area_recommendation", String.class);
        if (latestDt == null || latestDt.trim().isEmpty()) {
            throw new IllegalStateException("No data found in area_recommendation");
        }
        return latestDt;
    }

    private int normalizeLimit(int limit) {
        if (limit <= 0) {
            return 10;
        }
        return Math.min(limit, 100);
    }

    private Long queryLong(String sql, Object... args) {
        Long value = jdbcTemplate.queryForObject(sql, Long.class, args);
        return value == null ? 0L : value;
    }

    private Double queryDouble(String sql, Object... args) {
        Double value = jdbcTemplate.queryForObject(sql, Double.class, args);
        return value == null ? 0.0 : value;
    }

    private Map<String, Object> queryOne(String sql, Object... args) {
        List<Map<String, Object>> rows = jdbcTemplate.queryForList(sql, args);
        return rows.isEmpty() ? new HashMap<>() : rows.get(0);
    }

    private List<Map<String, Object>> queryList(String sql, Object... args) {
        return jdbcTemplate.queryForList(sql, args);
    }
}
