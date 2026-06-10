package com.lowaltitude.backend.controller;

import com.lowaltitude.backend.service.AnalysisService;
import org.springframework.web.bind.annotation.CrossOrigin;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;
import java.util.Map;

@CrossOrigin
@RestController
@RequestMapping("/api")
public class AnalysisController {
    private final AnalysisService analysisService;

    public AnalysisController(AnalysisService analysisService) {
        this.analysisService = analysisService;
    }

    @GetMapping("/health")
    public Map<String, Object> health() {
        return analysisService.health();
    }

    @GetMapping("/overview")
    public Map<String, Object> overview(@RequestParam(required = false) String dt) {
        return analysisService.overview(dt);
    }

    @GetMapping("/areas/recommendation")
    public List<Map<String, Object>> areaRecommendation(
            @RequestParam(required = false) String dt,
            @RequestParam(defaultValue = "10") int limit
    ) {
        return analysisService.areaRecommendation(dt, limit);
    }

    @GetMapping("/areas/overall-recommendation")
    public List<Map<String, Object>> areaOverallRecommendation(
            @RequestParam(defaultValue = "10") int limit
    ) {
        return analysisService.areaOverallRecommendation(limit);
    }

    @GetMapping("/areas/time-slot-recommendation")
    public List<Map<String, Object>> areaTimeSlotRecommendation(
            @RequestParam(required = false) String dt,
            @RequestParam(required = false) String timeSlot,
            @RequestParam(defaultValue = "10") int limit
    ) {
        return analysisService.areaTimeSlotRecommendation(dt, timeSlot, limit);
    }

    @GetMapping("/routes/efficiency")
    public List<Map<String, Object>> routeEfficiency(
            @RequestParam(required = false) String dt,
            @RequestParam(defaultValue = "10") int limit
    ) {
        return analysisService.routeEfficiency(dt, limit);
    }

    @GetMapping("/delivery/compare")
    public List<Map<String, Object>> deliveryCompare(
            @RequestParam(required = false) String dt,
            @RequestParam(defaultValue = "10") int limit
    ) {
        return analysisService.deliveryCompare(dt, limit);
    }

    @GetMapping("/traffic/pressure")
    public List<Map<String, Object>> trafficPressure(
            @RequestParam(required = false) String dt,
            @RequestParam(defaultValue = "10") int limit
    ) {
        return analysisService.trafficPressure(dt, limit);
    }

    @GetMapping("/map/areas")
    public List<Map<String, Object>> mapAreas(
            @RequestParam(required = false) String dt,
            @RequestParam(defaultValue = "daily") String mode
    ) {
        return analysisService.mapAreas(dt, mode);
    }

    @GetMapping("/map/routes")
    public List<Map<String, Object>> mapRoutes(
            @RequestParam(required = false) String dt,
            @RequestParam(required = false) String status
    ) {
        return analysisService.mapRoutes(dt, status);
    }
}
