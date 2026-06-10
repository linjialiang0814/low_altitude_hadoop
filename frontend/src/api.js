const API_BASE = import.meta.env.VITE_API_BASE || 'http://localhost:8081'

async function request(path) {
  const response = await fetch(`${API_BASE}${path}`)
  if (!response.ok) {
    throw new Error(`Request failed: ${response.status} ${response.statusText}`)
  }
  return response.json()
}

export function getOverview(dt) {
  const query = dt ? `?dt=${encodeURIComponent(dt)}` : ''
  return request(`/api/overview${query}`)
}

export function getAreaRecommendation(dt, limit = 10) {
  const params = new URLSearchParams({ limit: String(limit) })
  if (dt) params.set('dt', dt)
  return request(`/api/areas/recommendation?${params.toString()}`)
}

export function getAreaOverallRecommendation(limit = 10) {
  const params = new URLSearchParams({ limit: String(limit) })
  return request(`/api/areas/overall-recommendation?${params.toString()}`)
}

export function getAreaTimeSlotRecommendation(dt, timeSlot, limit = 10) {
  const params = new URLSearchParams({ limit: String(limit) })
  if (dt) params.set('dt', dt)
  if (timeSlot) params.set('timeSlot', timeSlot)
  return request(`/api/areas/time-slot-recommendation?${params.toString()}`)
}

export function getRouteEfficiency(dt, limit = 10) {
  const params = new URLSearchParams({ limit: String(limit) })
  if (dt) params.set('dt', dt)
  return request(`/api/routes/efficiency?${params.toString()}`)
}

export function getDeliveryCompare(dt, limit = 10) {
  const params = new URLSearchParams({ limit: String(limit) })
  if (dt) params.set('dt', dt)
  return request(`/api/delivery/compare?${params.toString()}`)
}

export function getTrafficPressure(dt, limit = 10) {
  const params = new URLSearchParams({ limit: String(limit) })
  if (dt) params.set('dt', dt)
  return request(`/api/traffic/pressure?${params.toString()}`)
}

export function getMapAreas(dt, mode = 'daily') {
  const params = new URLSearchParams({ mode })
  if (dt) params.set('dt', dt)
  return request(`/api/map/areas?${params.toString()}`)
}

export function getMapRoutes(dt, status) {
  const params = new URLSearchParams()
  if (dt) params.set('dt', dt)
  if (status) params.set('status', status)
  const query = params.toString()
  return request(`/api/map/routes${query ? `?${query}` : ''}`)
}
