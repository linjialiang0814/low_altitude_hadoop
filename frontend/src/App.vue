<template>
  <main class="page-shell">
    <header class="topbar">
      <div>
        <p class="eyebrow">Hadoop · Hive · Spark · MySQL</p>
        <h1>智慧交通与低空物流协同分析平台</h1>
      </div>
      <div class="actions">
        <input v-model="selectedDt" type="date" aria-label="选择日期" />
        <button type="button" @click="loadData" :disabled="loading">
          {{ loading ? '刷新中' : '刷新' }}
        </button>
      </div>
    </header>

    <section v-if="error" class="error-panel">
      {{ error }}
    </section>

    <section class="kpi-grid">
      <article class="kpi">
        <span>总订单量</span>
        <strong>{{ formatNumber(overview.total_order_count) }}</strong>
      </article>
      <article class="kpi">
        <span>低空可配送</span>
        <strong>{{ formatNumber(overview.uav_available_order_count) }}</strong>
      </article>
      <article class="kpi">
        <span>平均推荐分</span>
        <strong>{{ formatFixed(overview.avg_recommend_score) }}</strong>
      </article>
      <article class="kpi">
        <span>平均节省时间</span>
        <strong>{{ formatFixed(overview.avg_saved_time_min) }}<small> 分钟</small></strong>
      </article>
    </section>

    <section class="dashboard-grid">
      <article class="panel wide map-panel">
        <div class="panel-head">
          <div>
            <h2>深圳低空物流空间视图</h2>
            <span>{{ mapModeLabel }} · {{ mapAreas.length }} 个起降点 · {{ mapRoutes.length }} 条航线</span>
          </div>
          <div class="segmented">
            <button
              type="button"
              :class="{ active: mapMode === 'daily' }"
              @click="changeMapMode('daily')"
            >
              按日
            </button>
            <button
              type="button"
              :class="{ active: mapMode === 'overall' }"
              @click="changeMapMode('overall')"
            >
              总体
            </button>
          </div>
        </div>
        <div class="map-toolbar">
          <label>
            航线状态
            <select v-model="mapRouteStatus" @change="loadData">
              <option value="">全部</option>
              <option value="active">正常</option>
              <option value="limited">受限</option>
              <option value="closed">关闭</option>
            </select>
          </label>
          <span>实线：真实飞行指标 · 虚线：静态回退</span>
        </div>
        <div ref="mapElement" class="map-chart"></div>
        <div class="map-legend">
          <span><i class="dot high"></i>区域推荐热度</span>
          <span><i class="line low-risk"></i>高推荐航线</span>
          <span><i class="line medium-risk"></i>中推荐航线</span>
          <span><i class="line high-risk"></i>低推荐 / 高风险</span>
          <span><i class="pulse"></i>起降点</span>
        </div>
      </article>

      <article class="panel wide">
        <div class="panel-head">
          <h2>区域推荐排名</h2>
          <span>{{ activeDt }}</span>
        </div>
        <div ref="recommendationChart" class="chart"></div>
      </article>

      <article class="panel">
        <div class="panel-head">
          <h2>配送方式对比</h2>
          <span>分钟</span>
        </div>
        <div ref="deliveryChart" class="chart"></div>
      </article>

      <article class="panel">
        <div class="panel-head">
          <h2>航线综合推荐排行</h2>
          <span>Top 10</span>
        </div>
        <div ref="routeChart" class="chart"></div>
      </article>

      <article class="panel wide">
        <div class="panel-head">
          <h2>交通压力</h2>
          <span>拥堵指数</span>
        </div>
        <div ref="trafficChart" class="chart"></div>
      </article>
    </section>

    <section class="table-panel">
      <div class="panel-head">
        <h2>推荐区域明细</h2>
        <span>{{ areaRows.length }} 条</span>
      </div>
      <div class="table-wrap">
        <table>
          <thead>
            <tr>
              <th>区域</th>
              <th>类型</th>
              <th>订单</th>
              <th>可低空</th>
              <th>拥堵</th>
              <th>节省</th>
              <th>评分</th>
              <th>等级</th>
            </tr>
          </thead>
          <tbody>
            <tr v-for="row in areaRows" :key="row.area_id">
              <td>{{ row.area_name }}</td>
              <td>{{ row.area_type }}</td>
              <td>{{ formatNumber(row.order_count) }}</td>
              <td>{{ formatNumber(row.uav_available_order_count) }}</td>
              <td>{{ formatFixed(row.avg_congestion_index) }}</td>
              <td>{{ formatFixed(row.avg_saved_time_min) }}</td>
              <td>{{ formatFixed(row.area_recommend_score) }}</td>
              <td><span class="level">{{ row.recommend_level }}</span></td>
            </tr>
          </tbody>
        </table>
      </div>
    </section>
  </main>
</template>

<script setup>
import { computed, nextTick, onMounted, onUnmounted, ref } from 'vue'
import {
  getAreaRecommendation,
  getDeliveryCompare,
  getMapAreas,
  getMapRoutes,
  getOverview,
  getRouteEfficiency,
  getTrafficPressure,
} from './api'
import {
  deliveryCompareOption,
  mountChart,
  recommendationOption,
  routeRankOption,
  trafficPressureOption,
} from './charts'
import { mountLogisticsMap } from './logistics-map'

const selectedDt = ref('')
const overview = ref({})
const areaRows = ref([])
const deliveryRows = ref([])
const routeRows = ref([])
const trafficRows = ref([])
const mapAreas = ref([])
const mapRoutes = ref([])
const mapMode = ref('daily')
const mapRouteStatus = ref('')
const loading = ref(false)
const error = ref('')

const mapElement = ref(null)
const recommendationChart = ref(null)
const deliveryChart = ref(null)
const routeChart = ref(null)
const trafficChart = ref(null)
const chartInstances = []
let logisticsMapInstance = null

const activeDt = computed(() => selectedDt.value || overview.value.dt || '最新日期')
const mapModeLabel = computed(() => (mapMode.value === 'overall' ? '多日总体口径' : activeDt.value))

function formatNumber(value) {
  return Number(value || 0).toLocaleString('zh-CN')
}

function formatFixed(value) {
  return Number(value || 0).toFixed(2)
}

function disposeCharts() {
  while (chartInstances.length) {
    chartInstances.pop().dispose()
  }
}

function disposeMap() {
  if (!logisticsMapInstance) return
  logisticsMapInstance.dispose()
  logisticsMapInstance = null
}

function renderCharts() {
  disposeCharts()
  if (!recommendationChart.value) return
  if (!logisticsMapInstance && mapElement.value) {
    logisticsMapInstance = mountLogisticsMap(mapElement.value)
  }
  logisticsMapInstance?.update(mapAreas.value, mapRoutes.value)
  chartInstances.push(mountChart(recommendationChart.value, recommendationOption(areaRows.value)))
  chartInstances.push(mountChart(deliveryChart.value, deliveryCompareOption(deliveryRows.value)))
  chartInstances.push(mountChart(routeChart.value, routeRankOption(routeRows.value)))
  chartInstances.push(mountChart(trafficChart.value, trafficPressureOption(trafficRows.value)))
}

async function changeMapMode(mode) {
  if (mapMode.value === mode) return
  mapMode.value = mode
  await loadData()
}

async function loadData() {
  loading.value = true
  error.value = ''
  try {
    const dt = selectedDt.value || undefined
    const mapDt = mapMode.value === 'daily' ? dt : undefined
    const [
      overviewData,
      areaData,
      deliveryData,
      routeData,
      trafficData,
      mapAreaData,
      mapRouteData,
    ] = await Promise.all([
      getOverview(dt),
      getAreaRecommendation(dt, 10),
      getDeliveryCompare(dt, 10),
      getRouteEfficiency(dt, 10),
      getTrafficPressure(dt, 10),
      getMapAreas(mapDt, mapMode.value),
      getMapRoutes(dt, mapRouteStatus.value || undefined),
    ])

    overview.value = overviewData
    areaRows.value = areaData
    deliveryRows.value = deliveryData
    routeRows.value = routeData.reverse()
    trafficRows.value = trafficData
    mapAreas.value = mapAreaData
    mapRoutes.value = mapRouteData

    if (!selectedDt.value && overviewData.dt) {
      selectedDt.value = overviewData.dt
    }

    await nextTick()
    renderCharts()
  } catch (err) {
    error.value = err.message || '数据加载失败'
  } finally {
    loading.value = false
  }
}

onMounted(loadData)
onUnmounted(() => {
  disposeCharts()
  disposeMap()
})
</script>
