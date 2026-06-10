import L from 'leaflet'

const SHENZHEN_CENTER = [22.57, 114.05]

function numberValue(value, fallback = 0) {
  const parsed = Number(value)
  return Number.isFinite(parsed) ? parsed : fallback
}

function escapeHtml(value) {
  return String(value ?? '-')
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;')
    .replaceAll("'", '&#039;')
}

function heatColor(score) {
  if (score >= 80) return '#dc2626'
  if (score >= 70) return '#f59e0b'
  if (score >= 60) return '#16a34a'
  return '#2563eb'
}

function routeColor(score, riskLevel) {
  if (score >= 80) return '#16a34a'
  if (score >= 60) return '#f59e0b'
  if (riskLevel >= 4) return '#dc2626'
  return '#64748b'
}

function areaPopup(row) {
  return [
    `<strong>${escapeHtml(row.area_name)}</strong>`,
    `${escapeHtml(row.district_name)} / ${escapeHtml(row.area_type)}`,
    `推荐分：${numberValue(row.recommend_score).toFixed(2)} (${escapeHtml(row.recommend_level)})`,
    `订单量：${numberValue(row.order_count).toLocaleString('zh-CN')}`,
    `低空可配送：${numberValue(row.uav_available_order_count).toLocaleString('zh-CN')}`,
    `空域压力：${numberValue(row.airspace_control_pressure_score).toFixed(2)}`,
  ].join('<br/>')
}

function routePopup(row) {
  const score = numberValue(row.route_recommend_score)
  return [
    `<strong>${escapeHtml(row.start_area_name)} → ${escapeHtml(row.end_area_name)}</strong>`,
    `航线：${escapeHtml(row.route_id)}`,
    `综合推荐：${score.toFixed(2)} (${escapeHtml(row.route_recommend_level)})`,
    `实际飞行：${numberValue(row.flight_count)} 次`,
    `成功率：${(numberValue(row.success_rate) * 100).toFixed(1)}%`,
    `平均飞行：${numberValue(row.avg_flight_time_min).toFixed(2)} 分钟`,
    `风险等级：${numberValue(row.risk_level)}`,
    `指标来源：${escapeHtml(row.metric_source)}`,
  ].join('<br/>')
}

export function mountLogisticsMap(element) {
  const map = L.map(element, {
    center: SHENZHEN_CENTER,
    zoom: 10,
    zoomControl: true,
  })

  L.tileLayer('https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png', {
    attribution: '&copy; OpenStreetMap contributors',
    maxZoom: 18,
  }).addTo(map)

  const routeLayer = L.layerGroup().addTo(map)
  const heatLayer = L.layerGroup().addTo(map)
  const nodeLayer = L.layerGroup().addTo(map)

  function update(areaRows, routeRows) {
    routeLayer.clearLayers()
    heatLayer.clearLayers()
    nodeLayer.clearLayers()

    const bounds = []
    for (const row of routeRows) {
      const start = [numberValue(row.start_lat, NaN), numberValue(row.start_lng, NaN)]
      const end = [numberValue(row.end_lat, NaN), numberValue(row.end_lng, NaN)]
      if (!start.every(Number.isFinite) || !end.every(Number.isFinite)) continue
      const score = numberValue(row.route_recommend_score)
      const color = routeColor(score, numberValue(row.risk_level))
      L.polyline([start, end], {
        color,
        weight: 2.6,
        opacity: 0.78,
        dashArray: row.metric_source === 'flight_record' ? null : '7 7',
      })
        .bindPopup(routePopup(row))
        .addTo(routeLayer)
      bounds.push(start, end)
    }

    for (const row of areaRows) {
      const latLng = [numberValue(row.center_lat, NaN), numberValue(row.center_lng, NaN)]
      if (!latLng.every(Number.isFinite)) continue
      const score = numberValue(row.recommend_score)
      const color = heatColor(score)
      const radius = Math.max(11, Math.min(30, 11 + score / 6))
      L.circleMarker(latLng, {
        radius: radius * 1.8,
        stroke: false,
        fillColor: color,
        fillOpacity: 0.12,
        interactive: false,
      }).addTo(heatLayer)
      L.circleMarker(latLng, {
        radius,
        color: '#ffffff',
        weight: 2,
        fillColor: color,
        fillOpacity: 0.86,
      })
        .bindTooltip(escapeHtml(row.area_name), { direction: 'top', offset: [0, -8] })
        .bindPopup(areaPopup(row))
        .addTo(nodeLayer)
      bounds.push(latLng)
    }

    if (bounds.length) {
      map.fitBounds(bounds, { padding: [28, 28], maxZoom: 11 })
    }
    window.setTimeout(() => map.invalidateSize(), 0)
  }

  return {
    update,
    dispose() {
      map.remove()
    },
  }
}
