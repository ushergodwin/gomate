<template>
  <AdminLayout>
    <div v-if="loading" class="text-center py-5">
      <LoadingSpinner />
    </div>
    
    <div v-else>
      <!-- Revenue Summary Cards -->
      <div class="row g-3 mb-4">
        <div class="col-md-3">
          <StatCard
            title="Today's Revenue"
            :value="stats.revenue.today"
            format-as-currency
            icon="fas fa-calendar-day"
            color="primary"
          />
        </div>
        <div class="col-md-3">
          <StatCard
            title="This Week"
            :value="stats.revenue.week"
            format-as-currency
            icon="fas fa-calendar-week"
            color="success"
          />
        </div>
        <div class="col-md-3">
          <StatCard
            title="This Month"
            :value="stats.revenue.month"
            format-as-currency
            icon="fas fa-calendar-alt"
            color="info"
          />
        </div>
        <div class="col-md-3">
          <StatCard
            title="Total Revenue"
            :value="stats.revenue.total"
            format-as-currency
            icon="fas fa-dollar-sign"
            color="warning"
          />
        </div>
      </div>

      <!-- Counter Cards -->
      <div class="row g-3 mb-4">
        <div class="col-md-3">
          <StatCard
            title="Total Drivers"
            :value="stats.totalDrivers"
            icon="fas fa-id-card"
            color="primary"
          />
        </div>
        <div class="col-md-3">
          <StatCard
            title="Total Passengers"
            :value="stats.totalPassengers"
            icon="fas fa-users"
            color="success"
          />
        </div>
        <div class="col-md-3">
          <StatCard
            title="Active Trips"
            :value="stats.activeTrips"
            icon="fas fa-route"
            color="warning"
          />
        </div>
        <div class="col-md-3">
          <StatCard
            title="Total Payments"
            :value="stats.totalPayments"
            icon="fas fa-money-bill-wave"
            color="info"
          />
        </div>
      </div>

      <!-- Charts Row -->
      <div class="row g-3 mb-4">
        <div class="col-lg-8">
          <ChartCard title="Revenue Growth" :loading="chartsLoading.revenue">
            <apexchart
              v-if="revenueChartData"
              type="line"
              height="300"
              :options="revenueChartOptions"
              :series="revenueChartData"
            />
          </ChartCard>
        </div>
        <div class="col-lg-4">
          <ChartCard title="Trip Status Distribution" :loading="chartsLoading.status">
            <apexchart
              v-if="statusChartData"
              type="donut"
              height="300"
              :options="statusChartOptions"
              :series="statusChartData.series"
            />
          </ChartCard>
        </div>
      </div>

      <div class="row g-3 mb-4">
        <div class="col-lg-6">
          <ChartCard title="Trips per Day" :loading="chartsLoading.trips">
            <apexchart
              v-if="tripsChartData"
              type="bar"
              height="300"
              :options="tripsChartOptions"
              :series="tripsChartData"
            />
          </ChartCard>
        </div>
        <div class="col-lg-6">
          <ChartCard title="User Activity" :loading="chartsLoading.users">
            <apexchart
              v-if="usersChartData"
              type="pie"
              height="300"
              :options="usersChartOptions"
              :series="usersChartData.series"
            />
          </ChartCard>
        </div>
      </div>

      <!-- Latest Trips and Payments -->
      <div class="row g-3">
        <div class="col-lg-6">
          <DataTable
            title="Latest Trips"
            :columns="tripColumns"
            :data="latestTrips"
            :loading="loadingTrips"
          >
            <template #cell-trip_status="{ value }">
              <span :class="`badge bg-${getStatusBadgeClass(value)}`">
                {{ value }}
              </span>
            </template>
            <template #cell-amount="{ value }">
              {{ formatCurrency(value) }}
            </template>
          </DataTable>
        </div>
        <div class="col-lg-6">
          <DataTable
            title="Latest Payments"
            :columns="paymentColumns"
            :data="latestPayments"
            :loading="loadingPayments"
          >
            <template #cell-status="{ value }">
              <span :class="`badge bg-${getPaymentStatusBadgeClass(value)}`">
                {{ value === 'completed' ? 'Successful' : value === 'success' ? 'Success' : value }}
              </span>
            </template>
            <template #cell-amount="{ value }">
              {{ formatCurrency(value) }}
            </template>
          </DataTable>
        </div>
      </div>
    </div>
  </AdminLayout>
</template>

<script setup>
import { ref, onMounted, computed } from 'vue'
import AdminLayout from '../../layouts/AdminLayout.vue'
import StatCard from '../../components/StatCard.vue'
import ChartCard from '../../components/ChartCard.vue'
import DataTable from '../../components/DataTable.vue'
import LoadingSpinner from '../../components/LoadingSpinner.vue'
import { useDashboardStore } from '../../store/dashboard'
import { getRevenueByDay } from '../../api/revenue'
import { getLatestPayments } from '../../api/payments'
import { getTripsPerDay, getTripStatusDistribution, getLatestTrips } from '../../api/trips'
import { getTotalDrivers } from '../../api/drivers'
import { getTotalPassengers } from '../../api/passengers'
import { formatCurrency } from '../../utils/formatters'

const dashboardStore = useDashboardStore()

const loading = ref(true)
const chartsLoading = ref({
  revenue: false,
  status: false,
  trips: false,
  users: false
})
const loadingTrips = ref(false)
const loadingPayments = ref(false)

const stats = computed(() => dashboardStore.stats)
const revenueChartData = ref(null)
const statusChartData = ref(null)
const tripsChartData = ref(null)
const usersChartData = ref(null)
const latestTrips = ref([])
const latestPayments = ref([])

const tripColumns = [
  { key: 'id', label: 'ID' },
  { key: 'origin', label: 'Origin' },
  { key: 'destination', label: 'Destination' },
  { key: 'trip_status', label: 'Status' },
  { key: 'amount', label: 'Amount' }
]

const paymentColumns = [
  { key: 'id', label: 'ID' },
  { key: 'amount', label: 'Amount' },
  { key: 'status', label: 'Status' },
  { key: 'payment_type', label: 'Type' },
  { key: 'created_at', label: 'Date', format: 'date' }
]

const revenueChartOptions = {
  chart: {
    type: 'line',
    toolbar: { show: false }
  },
  xaxis: {
    type: 'datetime',
    labels: { format: 'MMM dd' }
  },
  yaxis: {
    labels: {
      formatter: (val) => formatCurrency(val)
    }
  },
  stroke: { curve: 'smooth', width: 3 },
  colors: ['#F7941D']
}

const statusChartOptions = {
  chart: { type: 'donut' },
  labels: ['Completed', 'Cancelled', 'Upcoming', 'In Progress'],
  colors: ['#198754', '#dc3545', '#0dcaf0', '#FFB700'],
  legend: { position: 'bottom' }
}

const tripsChartOptions = {
  chart: {
    type: 'bar',
    toolbar: { show: false }
  },
  xaxis: {
    type: 'datetime',
    labels: { format: 'MMM dd' }
  },
  colors: ['#F7941D']
}

const usersChartOptions = {
  chart: { type: 'pie' },
  labels: ['Drivers', 'Passengers'],
  colors: ['#F7941D', '#198754'],
  legend: { position: 'bottom' }
}

async function loadDashboardData() {
  loading.value = true
  
  try {
    // Load stats
    await dashboardStore.fetchDashboardStats()
    
    // Load charts data
    await Promise.all([
      loadRevenueChart(),
      loadStatusChart(),
      loadTripsChart(),
      loadUsersChart(),
      loadLatestData()
    ])
  } catch (error) {
    console.error('Error loading dashboard data:', error)
  } finally {
    loading.value = false
  }
}

async function loadRevenueChart() {
  chartsLoading.value.revenue = true
  try {
    const endDate = new Date().toISOString()
    const startDate = new Date(Date.now() - 30 * 24 * 60 * 60 * 1000).toISOString()
    const data = await getRevenueByDay(startDate, endDate)
    
    revenueChartData.value = [{
      name: 'Revenue',
      data: data.map(item => [new Date(item.date).getTime(), item.amount])
    }]
  } catch (error) {
    console.error('Error loading revenue chart:', error)
  } finally {
    chartsLoading.value.revenue = false
  }
}

async function loadStatusChart() {
  chartsLoading.value.status = true
  try {
    const distribution = await getTripStatusDistribution()
    statusChartData.value = {
      series: [
        distribution.completed || 0,
        distribution.cancelled || 0,
        distribution.upcoming || 0,
        distribution.in_progress || 0
      ]
    }
  } catch (error) {
    console.error('Error loading status chart:', error)
  } finally {
    chartsLoading.value.status = false
  }
}

async function loadTripsChart() {
  chartsLoading.value.trips = true
  try {
    const endDate = new Date().toISOString()
    const startDate = new Date(Date.now() - 30 * 24 * 60 * 60 * 1000).toISOString()
    const data = await getTripsPerDay(startDate, endDate)
    
    tripsChartData.value = [{
      name: 'Trips',
      data: data.map(item => ({
        x: new Date(item.date).getTime(),
        y: item.count
      }))
    }]
  } catch (error) {
    console.error('Error loading trips chart:', error)
  } finally {
    chartsLoading.value.trips = false
  }
}

async function loadUsersChart() {
  chartsLoading.value.users = true
  try {
    const drivers = await getTotalDrivers()
    const passengers = await getTotalPassengers()
    
    usersChartData.value = {
      series: [drivers, passengers]
    }
  } catch (error) {
    console.error('Error loading users chart:', error)
  } finally {
    chartsLoading.value.users = false
  }
}

async function loadLatestData() {
  loadingTrips.value = true
  loadingPayments.value = true
  
  try {
    const [trips, payments] = await Promise.all([
      getLatestTrips(10),
      getLatestPayments(10)
    ])
    
    latestTrips.value = trips
    latestPayments.value = payments
  } catch (error) {
    console.error('Error loading latest data:', error)
  } finally {
    loadingTrips.value = false
    loadingPayments.value = false
  }
}

function getStatusBadgeClass(status) {
  const map = {
    completed: 'success',
    cancelled: 'danger',
    upcoming: 'info',
    in_progress: 'warning'
  }
  return map[status] || 'secondary'
}

function getPaymentStatusBadgeClass(status) {
  const map = {
    success: 'success',
    completed: 'success', // Treat "completed" as success
    failed: 'danger',
    pending: 'warning'
  }
  return map[status] || 'secondary'
}

onMounted(() => {
  loadDashboardData()
})
</script>

