import * as echarts from 'echarts'

export function mountChart(element, option) {
  const chart = echarts.init(element)
  chart.setOption(option)
  const resize = () => chart.resize()
  window.addEventListener('resize', resize)
  return {
    chart,
    dispose() {
      window.removeEventListener('resize', resize)
      chart.dispose()
    },
  }
}

export function recommendationOption(rows) {
  return {
    grid: { left: 48, right: 18, top: 24, bottom: 58 },
    tooltip: { trigger: 'axis' },
    xAxis: {
      type: 'category',
      data: rows.map((row) => row.area_name),
      axisLabel: { rotate: 35, fontSize: 11 },
    },
    yAxis: { type: 'value', min: 0, max: 100 },
    series: [
      {
        type: 'bar',
        data: rows.map((row) => Number(row.area_recommend_score || 0).toFixed(2)),
        itemStyle: { color: '#2f80ed' },
        barMaxWidth: 28,
      },
    ],
  }
}

export function deliveryCompareOption(rows) {
  return {
    grid: { left: 48, right: 18, top: 24, bottom: 58 },
    tooltip: { trigger: 'axis' },
    legend: { top: 0, right: 12 },
    xAxis: {
      type: 'category',
      data: rows.map((row) => row.area_name),
      axisLabel: { rotate: 35, fontSize: 11 },
    },
    yAxis: { type: 'value', name: '分钟' },
    series: [
      {
        name: '地面',
        type: 'bar',
        data: rows.map((row) => Number(row.avg_ground_time_min || 0).toFixed(2)),
        itemStyle: { color: '#d97706' },
        barMaxWidth: 20,
      },
      {
        name: '低空',
        type: 'bar',
        data: rows.map((row) => Number(row.avg_uav_time_min || 0).toFixed(2)),
        itemStyle: { color: '#059669' },
        barMaxWidth: 20,
      },
    ],
  }
}

export function routeRankOption(rows) {
  return {
    grid: { left: 112, right: 18, top: 24, bottom: 30 },
    tooltip: { trigger: 'axis' },
    xAxis: { type: 'value', min: 0, max: 100 },
    yAxis: {
      type: 'category',
      data: rows.map((row) => `${row.start_area_name} → ${row.end_area_name}`),
      axisLabel: { fontSize: 11 },
    },
    series: [
      {
        type: 'bar',
        data: rows.map((row) => Number(row.route_recommend_score || row.route_stability_score || 0).toFixed(2)),
        itemStyle: { color: '#7c3aed' },
        barMaxWidth: 18,
      },
    ],
  }
}

export function trafficPressureOption(rows) {
  return {
    grid: { left: 48, right: 18, top: 24, bottom: 58 },
    tooltip: { trigger: 'axis' },
    xAxis: {
      type: 'category',
      data: rows.map((row) => row.area_name),
      axisLabel: { rotate: 35, fontSize: 11 },
    },
    yAxis: { type: 'value', min: 0, max: 10 },
    series: [
      {
        type: 'line',
        smooth: true,
        data: rows.map((row) => Number(row.avg_congestion_index || 0).toFixed(2)),
        symbolSize: 7,
        lineStyle: { width: 3, color: '#dc2626' },
        itemStyle: { color: '#dc2626' },
      },
    ],
  }
}

function numberValue(value, fallback = 0) {
  const parsed = Number(value)
  return Number.isFinite(parsed) ? parsed : fallback
}

function axisRange(values, padding) {
  const validValues = values.map(Number).filter(Number.isFinite)
  if (!validValues.length) {
    return { min: 0, max: 1 }
  }
  return {
    min: Math.min(...validValues) - padding,
    max: Math.max(...validValues) + padding,
  }
}

function fieldValue(row, names, fallback = undefined) {
  for (const name of names) {
    if (row[name] !== undefined && row[name] !== null && row[name] !== '') {
      return row[name]
    }
  }
  return fallback
}

function routeColor(riskLevel) {
  if (riskLevel <= 1) return '#16a34a'
  if (riskLevel === 2) return '#f59e0b'
  return '#dc2626'
}

export function logisticsMapOption(areaRows, routeRows, mode) {
  const areaCoordinateById = new Map()
  const lngRange = axisRange(areaRows.map((row) => fieldValue(row, ['center_lng', 'CENTER_LNG'])), 0.05)
  const latRange = axisRange(areaRows.map((row) => fieldValue(row, ['center_lat', 'CENTER_LAT'])), 0.035)
  const scoreValues = areaRows.map((row) => numberValue(fieldValue(row, ['recommend_score', 'RECOMMEND_SCORE'])))
  const maxScore = Math.max(100, ...scoreValues)
  const minScore = Math.min(0, ...scoreValues)

  const areaData = areaRows
    .filter((row) => fieldValue(row, ['center_lng', 'CENTER_LNG']) && fieldValue(row, ['center_lat', 'CENTER_LAT']))
    .map((row) => {
      const areaId = fieldValue(row, ['area_id', 'AREA_ID'])
      const lng = numberValue(fieldValue(row, ['center_lng', 'CENTER_LNG']))
      const lat = numberValue(fieldValue(row, ['center_lat', 'CENTER_LAT']))
      const score = numberValue(fieldValue(row, ['recommend_score', 'RECOMMEND_SCORE']))
      const orderCount = numberValue(fieldValue(row, ['order_count', 'ORDER_COUNT']))
      areaCoordinateById.set(areaId, [lng, lat])
      return {
        name: fieldValue(row, ['area_name', 'AREA_NAME'], areaId),
        value: [
          lng,
          lat,
          score,
          orderCount,
          numberValue(fieldValue(row, ['airspace_control_pressure_score', 'AIRSPACE_CONTROL_PRESSURE_SCORE'])),
        ],
        areaId,
        districtName: fieldValue(row, ['district_name', 'DISTRICT_NAME'], '-'),
        areaType: fieldValue(row, ['area_type', 'AREA_TYPE'], '-'),
        recommendLevel: fieldValue(row, ['recommend_level', 'RECOMMEND_LEVEL'], '-'),
        logisticsDemandLevel: fieldValue(row, ['logistics_demand_level', 'LOGISTICS_DEMAND_LEVEL'], '-'),
        symbolSize: Math.max(12, Math.min(34, 12 + score / 4 + Math.sqrt(orderCount || 0) / 2)),
      }
    })

  const routeData = routeRows
    .map((row) => {
      const startAreaId = fieldValue(row, ['start_area_id', 'START_AREA_ID'])
      const endAreaId = fieldValue(row, ['end_area_id', 'END_AREA_ID'])
      const fallbackStart = areaCoordinateById.get(startAreaId) || []
      const fallbackEnd = areaCoordinateById.get(endAreaId) || []
      const startLng = numberValue(fieldValue(row, ['start_lng', 'START_LNG'], fallbackStart[0]), NaN)
      const startLat = numberValue(fieldValue(row, ['start_lat', 'START_LAT'], fallbackStart[1]), NaN)
      const endLng = numberValue(fieldValue(row, ['end_lng', 'END_LNG'], fallbackEnd[0]), NaN)
      const endLat = numberValue(fieldValue(row, ['end_lat', 'END_LAT'], fallbackEnd[1]), NaN)
      const riskLevel = numberValue(fieldValue(row, ['risk_level', 'RISK_LEVEL']))
      return {
        name: `${fieldValue(row, ['start_area_name', 'START_AREA_NAME'], startAreaId)} -> ${fieldValue(row, ['end_area_name', 'END_AREA_NAME'], endAreaId)}`,
        value: [startLng, startLat, endLng, endLat, riskLevel],
        riskLevel,
        routeId: fieldValue(row, ['route_id', 'ROUTE_ID']),
        successRate: numberValue(fieldValue(row, ['success_rate', 'SUCCESS_RATE'])),
        distance: numberValue(fieldValue(row, ['flight_distance_km', 'FLIGHT_DISTANCE_KM'])),
        flightTime: numberValue(fieldValue(row, ['avg_flight_time_min', 'AVG_FLIGHT_TIME_MIN'])),
        status: fieldValue(row, ['route_status', 'ROUTE_STATUS'], '-'),
      }
    })
    .filter((row) => row.value.slice(0, 4).every(Number.isFinite))

  return {
    color: ['#16a34a', '#f59e0b', '#dc2626'],
    grid: { left: 48, right: 28, top: 28, bottom: 42 },
    tooltip: {
      trigger: 'item',
      formatter(params) {
        const data = params.data || {}
        if (params.seriesType === 'custom') {
          return [
            `<strong>${data.name}</strong>`,
            `航线：${data.routeId}`,
            `距离：${data.distance.toFixed(2)} km`,
            `平均飞行：${data.flightTime.toFixed(2)} 分钟`,
            `成功率：${(data.successRate * 100).toFixed(1)}%`,
            `风险等级：${data.riskLevel}`,
            `状态：${data.status}`,
          ].join('<br/>')
        }
        const value = data.value || []
        return [
          `<strong>${data.name}</strong>`,
          `区域：${data.districtName} / ${data.areaType}`,
          `推荐分：${numberValue(value[2]).toFixed(2)} (${data.recommendLevel})`,
          `订单量：${numberValue(value[3]).toLocaleString('zh-CN')}`,
          `空域压力：${numberValue(value[4]).toFixed(2)}`,
          `需求等级：${data.logisticsDemandLevel}`,
        ].join('<br/>')
      },
    },
    legend: {
      top: 0,
      right: 10,
      data: ['起降点热度', '低空航线'],
    },
    visualMap: {
      min: minScore,
      max: maxScore,
      dimension: 2,
      seriesIndex: 1,
      left: 8,
      bottom: 8,
      calculable: false,
      text: ['高', '低'],
      inRange: {
        color: ['#1d4ed8', '#16a34a', '#f59e0b', '#dc2626'],
      },
    },
    xAxis: {
      type: 'value',
      min: lngRange.min,
      max: lngRange.max,
      name: '经度',
      axisLabel: { formatter: '{value}' },
      splitLine: { lineStyle: { color: '#e5edf5' } },
    },
    yAxis: {
      type: 'value',
      min: latRange.min,
      max: latRange.max,
      name: '纬度',
      axisLabel: { formatter: '{value}' },
      splitLine: { lineStyle: { color: '#e5edf5' } },
    },
    series: [
      {
        name: '低空航线',
        type: 'custom',
        coordinateSystem: 'cartesian2d',
        data: routeData,
        renderItem(params, api) {
          const start = api.coord([api.value(0), api.value(1)])
          const end = api.coord([api.value(2), api.value(3)])
          const riskLevel = numberValue(api.value(4))
          const stroke = routeColor(riskLevel)
          return {
            type: 'line',
            shape: {
              x1: start[0],
              y1: start[1],
              x2: end[0],
              y2: end[1],
            },
            style: {
              stroke,
              lineWidth: 2.2,
              opacity: 0.76,
              shadowBlur: 5,
              shadowColor: 'rgba(15, 23, 42, 0.18)',
            },
          }
        },
        silent: false,
      },
      {
        name: '起降点热度',
        type: 'effectScatter',
        coordinateSystem: 'cartesian2d',
        zlevel: 2,
        data: areaData,
        encode: { x: 0, y: 1, value: 2 },
        rippleEffect: { scale: mode === 'overall' ? 3.2 : 2.4, brushType: 'stroke' },
        label: {
          show: true,
          formatter: '{b}',
          position: 'right',
          color: '#172033',
          fontSize: 11,
        },
        itemStyle: {
          borderColor: '#ffffff',
          borderWidth: 2,
          shadowBlur: 12,
          shadowColor: 'rgba(15, 23, 42, 0.18)',
        },
      },
    ],
  }
}
