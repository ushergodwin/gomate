<template>
  <AdminLayout>
    <div class="d-flex justify-content-between align-items-center mb-4">
      <h2>Ratings Management</h2>
    </div>

    <!-- Tabs -->
    <ul class="nav nav-tabs mb-4" role="tablist">
      <li class="nav-item" role="presentation">
        <button
          class="nav-link"
          :class="{ active: activeTab === 'driver' }"
          @click="activeTab = 'driver'"
        >
          Driver Ratings
        </button>
      </li>
      <li class="nav-item" role="presentation">
        <button
          class="nav-link"
          :class="{ active: activeTab === 'passenger' }"
          @click="activeTab = 'passenger'"
        >
          Passenger Ratings
        </button>
      </li>
    </ul>

    <!-- Driver Ratings -->
    <div v-if="activeTab === 'driver'">
      <div class="row g-3 mb-4">
        <div class="col-md-6">
          <ChartCard title="Average Driver Rating Trend" :loading="chartsLoading.driverTrend">
            <apexchart
              v-if="driverTrendData"
              type="line"
              height="300"
              :options="trendChartOptions"
              :series="driverTrendData"
            />
          </ChartCard>
        </div>
        <div class="col-md-6">
          <div class="card shadow-sm">
            <div class="card-header bg-white">
              <h5 class="mb-0">Top Rated Drivers</h5>
            </div>
            <div class="card-body">
              <div v-if="loadingTopDrivers" class="text-center py-3">
                <div class="spinner-border" role="status"></div>
              </div>
              <div v-else-if="topDrivers.length === 0" class="text-center text-muted py-3">
                No drivers found
              </div>
              <div v-else>
                <div
                  v-for="driver in topDrivers"
                  :key="driver.id"
                  class="d-flex justify-content-between align-items-center mb-3 pb-3 border-bottom"
                >
                  <div>
                    <strong>{{ driver.user?.first_name }} {{ driver.user?.last_name }}</strong>
                    <br />
                    <small class="text-muted">{{ driver.license_number }}</small>
                  </div>
                  <div class="text-end">
                    <div class="h5 mb-0">{{ driver.averageRating }} ⭐</div>
                    <small class="text-muted">{{ driver.totalRatings }} ratings</small>
                  </div>
                </div>
              </div>
            </div>
          </div>
        </div>
      </div>

      <DataTable
        title="Driver Ratings"
        :columns="driverColumns"
        :data="driverRatings"
        :loading="loadingDriverRatings"
        :error="errorDriverRatings"
        :pagination="true"
        :current-page="driverPage"
        :page-size="pageSize"
        :total="driverTotal"
        :actions="driverRatingActions"
        @page-change="handleDriverPageChange"
        @action="handleDriverRatingAction"
      >
        <template #cell-rating_value="{ value }">
          {{ value }} ⭐
        </template>
        <template #cell-driver="{ row }">
          <span v-if="row.driver?.user">
            {{ row.driver.user.first_name }} {{ row.driver.user.last_name }}
          </span>
        </template>
      </DataTable>
    </div>

    <!-- Passenger Ratings -->
    <div v-if="activeTab === 'passenger'">
      <div class="row g-3 mb-4">
        <div class="col-md-6">
          <ChartCard title="Average Passenger Rating Trend" :loading="chartsLoading.passengerTrend">
            <apexchart
              v-if="passengerTrendData"
              type="line"
              height="300"
              :options="trendChartOptions"
              :series="passengerTrendData"
            />
          </ChartCard>
        </div>
        <div class="col-md-6">
          <div class="card shadow-sm">
            <div class="card-header bg-white">
              <h5 class="mb-0">Average Ratings</h5>
            </div>
            <div class="card-body text-center">
              <div v-if="loadingAvgRatings" class="py-3">
                <div class="spinner-border" role="status"></div>
              </div>
              <div v-else>
                <div class="mb-4">
                  <h3>{{ avgDriverRating }} ⭐</h3>
                  <p class="text-muted mb-0">Average Driver Rating</p>
                </div>
                <hr />
                <div>
                  <h3>{{ avgPassengerRating }} ⭐</h3>
                  <p class="text-muted mb-0">Average Passenger Rating</p>
                </div>
              </div>
            </div>
          </div>
        </div>
      </div>

      <DataTable
        title="Passenger Ratings"
        :columns="passengerColumns"
        :data="passengerRatings"
        :loading="loadingPassengerRatings"
        :error="errorPassengerRatings"
        :pagination="true"
        :current-page="passengerPage"
        :page-size="pageSize"
        :total="passengerTotal"
        :actions="passengerRatingActions"
        @page-change="handlePassengerPageChange"
        @action="handlePassengerRatingAction"
      >
        <template #cell-rating_value="{ value }">
          {{ value }} ⭐
        </template>
        <template #cell-passenger="{ row }">
          <span v-if="row.passenger?.user">
            {{ row.passenger.user.first_name }} {{ row.passenger.user.last_name }}
          </span>
        </template>
      </DataTable>
    </div>
  </AdminLayout>
</template>

<script setup>
import { ref, onMounted, watch } from 'vue'
import AdminLayout from '../../layouts/AdminLayout.vue'
import ChartCard from '../../components/ChartCard.vue'
import DataTable from '../../components/DataTable.vue'
import {
  fetchDriverRatings,
  fetchPassengerRatings,
  getAverageDriverRating,
  getAveragePassengerRating,
  getRatingsTrend,
  getTopRatedDrivers
} from '../../api/ratings'
import { ratingCrud } from '../../api/crud'
import { showSuccess, showError, showDeleteConfirm } from '../../utils/swal'

const activeTab = ref('driver')
const pageSize = ref(10)

// Driver ratings
const driverRatings = ref([])
const loadingDriverRatings = ref(false)
const errorDriverRatings = ref(null)
const driverPage = ref(1)
const driverTotal = ref(0)
const topDrivers = ref([])
const loadingTopDrivers = ref(false)

// Passenger ratings
const passengerRatings = ref([])
const loadingPassengerRatings = ref(false)
const errorPassengerRatings = ref(null)
const passengerPage = ref(1)
const passengerTotal = ref(0)

// Charts
const chartsLoading = ref({
  driverTrend: false,
  passengerTrend: false
})
const driverTrendData = ref(null)
const passengerTrendData = ref(null)
const avgDriverRating = ref(0)
const avgPassengerRating = ref(0)
const loadingAvgRatings = ref(false)

const driverColumns = [
  { key: 'id', label: 'ID' },
  { key: 'driver', label: 'Driver' },
  { key: 'rating_value', label: 'Rating' },
  { key: 'comment', label: 'Comment' },
  { key: 'created_at', label: 'Date', format: 'date' }
]

const passengerColumns = [
  { key: 'id', label: 'ID' },
  { key: 'passenger', label: 'Passenger' },
  { key: 'rating_value', label: 'Rating' },
  { key: 'comment', label: 'Comment' },
  { key: 'created_at', label: 'Date', format: 'date' }
]

const driverRatingActions = [
  { key: 'delete', label: 'Delete', icon: 'fas fa-trash', class: 'btn-outline-danger' }
]

const passengerRatingActions = [
  { key: 'delete', label: 'Delete', icon: 'fas fa-trash', class: 'btn-outline-danger' }
]

const trendChartOptions = {
  chart: {
    type: 'line',
    toolbar: { show: false }
  },
  xaxis: {
    type: 'datetime',
    labels: { format: 'MMM dd' }
  },
  yaxis: {
    min: 0,
    max: 5,
    labels: {
      formatter: (val) => val.toFixed(1) + ' ⭐'
    }
  },
  stroke: { curve: 'smooth', width: 3 },
  colors: ['#F7941D']
}

async function loadDriverRatings() {
  loadingDriverRatings.value = true
  errorDriverRatings.value = null
  
  try {
    const result = await fetchDriverRatings(driverPage.value, pageSize.value)
    driverRatings.value = result.data
    driverTotal.value = result.total
  } catch (err) {
    errorDriverRatings.value = err.message || 'Failed to load driver ratings'
  } finally {
    loadingDriverRatings.value = false
  }
}

async function loadPassengerRatings() {
  loadingPassengerRatings.value = true
  errorPassengerRatings.value = null
  
  try {
    const result = await fetchPassengerRatings(passengerPage.value, pageSize.value)
    passengerRatings.value = result.data
    passengerTotal.value = result.total
  } catch (err) {
    errorPassengerRatings.value = err.message || 'Failed to load passenger ratings'
  } finally {
    loadingPassengerRatings.value = false
  }
}

async function loadTopDrivers() {
  loadingTopDrivers.value = true
  try {
    topDrivers.value = await getTopRatedDrivers(10)
  } catch (err) {
    console.error('Error loading top drivers:', err)
  } finally {
    loadingTopDrivers.value = false
  }
}

async function loadAverageRatings() {
  loadingAvgRatings.value = true
  try {
    const [driver, passenger] = await Promise.all([
      getAverageDriverRating(),
      getAveragePassengerRating()
    ])
    avgDriverRating.value = driver
    avgPassengerRating.value = passenger
  } catch (err) {
    console.error('Error loading average ratings:', err)
  } finally {
    loadingAvgRatings.value = false
  }
}

async function loadTrendCharts() {
  const endDate = new Date().toISOString()
  const startDate = new Date(Date.now() - 30 * 24 * 60 * 60 * 1000).toISOString()
  
  // Driver trend
  chartsLoading.value.driverTrend = true
  try {
    const data = await getRatingsTrend(startDate, endDate, 'driver')
    driverTrendData.value = [{
      name: 'Average Rating',
      data: data.map(item => [new Date(item.date).getTime(), item.average])
    }]
  } catch (err) {
    console.error('Error loading driver trend:', err)
  } finally {
    chartsLoading.value.driverTrend = false
  }
  
  // Passenger trend
  chartsLoading.value.passengerTrend = true
  try {
    const data = await getRatingsTrend(startDate, endDate, 'passenger')
    passengerTrendData.value = [{
      name: 'Average Rating',
      data: data.map(item => [new Date(item.date).getTime(), item.average])
    }]
  } catch (err) {
    console.error('Error loading passenger trend:', err)
  } finally {
    chartsLoading.value.passengerTrend = false
  }
}

function handleDriverPageChange(page) {
  driverPage.value = page
  loadDriverRatings()
}

function handlePassengerPageChange(page) {
  passengerPage.value = page
  loadPassengerRatings()
}

async function handleDriverRatingAction(action, row) {
  if (action === 'delete') {
    const result = await showDeleteConfirm('this rating')
    if (result.isConfirmed) {
      try {
        await ratingCrud.deleteDriverRating(row.id)
        await loadDriverRatings()
        showSuccess('Rating deleted successfully')
      } catch (err) {
        showError('Failed to delete rating', err.message)
      }
    }
  }
}

async function handlePassengerRatingAction(action, row) {
  if (action === 'delete') {
    const result = await showDeleteConfirm('this rating')
    if (result.isConfirmed) {
      try {
        await ratingCrud.deletePassengerRating(row.id)
        await loadPassengerRatings()
        showSuccess('Rating deleted successfully')
      } catch (err) {
        showError('Failed to delete rating', err.message)
      }
    }
  }
}

watch(activeTab, (newTab) => {
  if (newTab === 'driver') {
    loadDriverRatings()
    loadTopDrivers()
  } else {
    loadPassengerRatings()
  }
})

onMounted(() => {
  loadDriverRatings()
  loadTopDrivers()
  loadAverageRatings()
  loadTrendCharts()
})
</script>

