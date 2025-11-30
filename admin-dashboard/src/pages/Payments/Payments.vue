<template>
  <AdminLayout>
    <div class="d-flex justify-content-between align-items-center mb-4">
      <h2>Payments & Revenue</h2>
      <button class="btn btn-primary" @click="exportToCSV" :disabled="exporting">
        <span v-if="exporting" class="spinner-border spinner-border-sm me-2" role="status"></span>
        <i v-else class="fas fa-download me-2"></i>{{ exporting ? 'Exporting...' : 'Export CSV' }}
      </button>
    </div>

    <!-- Revenue Summary -->
    <div class="row g-3 mb-4">
      <div class="col-md-3">
        <StatCard
          title="Today's Revenue"
          :value="revenueSummary.today"
          format-as-currency
          icon="fas fa-calendar-day"
          color="primary"
        />
      </div>
      <div class="col-md-3">
        <StatCard
          title="This Week"
          :value="revenueSummary.week"
          format-as-currency
          icon="fas fa-calendar-week"
          color="success"
        />
      </div>
      <div class="col-md-3">
        <StatCard
          title="This Month"
          :value="revenueSummary.month"
          format-as-currency
          icon="fas fa-calendar-alt"
          color="info"
        />
      </div>
      <div class="col-md-3">
        <StatCard
          title="Total Revenue"
          :value="revenueSummary.total"
          format-as-currency
          icon="fas fa-dollar-sign"
          color="warning"
        />
      </div>
    </div>

    <!-- Charts -->
    <div class="row g-3 mb-4">
      <div class="col-lg-8">
        <ChartCard title="Revenue by Day" :loading="chartsLoading.revenue">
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
        <ChartCard title="Payment Success Ratio" :loading="chartsLoading.success">
          <apexchart
            v-if="successChartData"
            type="donut"
            height="300"
            :options="successChartOptions"
            :series="successChartData.series"
          />
        </ChartCard>
      </div>
    </div>

    <div class="row g-3 mb-4">
      <div class="col-12">
        <ChartCard title="Wallet Top-up Growth" :loading="chartsLoading.topup">
          <apexchart
            v-if="topupChartData"
            type="area"
            height="300"
            :options="topupChartOptions"
            :series="topupChartData"
          />
        </ChartCard>
      </div>
    </div>

    <!-- Filters -->
    <div class="card shadow-sm mb-4">
      <div class="card-body">
        <div class="row g-3">
          <div class="col-md-3">
            <label class="form-label">Status</label>
            <select v-model="filters.status" class="form-select" @change="applyFilters">
              <option value="">All Status</option>
              <option value="success">Success</option>
              <option value="completed">Successful</option>
              <option value="failed">Failed</option>
              <option value="pending">Pending</option>
            </select>
          </div>
          <div class="col-md-3">
            <label class="form-label">Payment Type</label>
            <select v-model="filters.paymentType" class="form-select" @change="applyFilters">
              <option value="">All Types</option>
              <option value="trip">Trip</option>
              <option value="wallet_topup">Wallet Top-up</option>
            </select>
          </div>
          <div class="col-md-3">
            <label class="form-label">Start Date</label>
            <input v-model="filters.startDate" type="date" class="form-control" @change="applyFilters" />
          </div>
          <div class="col-md-3">
            <label class="form-label">End Date</label>
            <input v-model="filters.endDate" type="date" class="form-control" @change="applyFilters" />
          </div>
        </div>
      </div>
    </div>

    <DataTable
      title="All Payments"
      :columns="columns"
      :data="payments"
      :loading="loading"
      :error="error"
      :pagination="true"
      :current-page="currentPage"
      :page-size="pageSize"
      :total="total"
      @page-change="handlePageChange"
    >
      <template #cell-status="{ value }">
        <span :class="`badge bg-${getStatusBadgeClass(value)}`">
          {{ formatPaymentStatusLabel(value) }}
        </span>
      </template>
      <template #cell-amount="{ value }">
        {{ formatCurrency(value) }}
      </template>
    </DataTable>
  </AdminLayout>
</template>

<script setup>
import { ref, onMounted } from 'vue'
import AdminLayout from '../../layouts/AdminLayout.vue'
import StatCard from '../../components/StatCard.vue'
import ChartCard from '../../components/ChartCard.vue'
import DataTable from '../../components/DataTable.vue'
import {
  fetchPayments,
  getPaymentSuccessRatio,
  exportPaymentsToCSV
} from '../../api/payments'
import {
  getRevenueSummary,
  getRevenueByDay,
  getWalletTopupGrowth
} from '../../api/revenue'
import { showError, showSuccess } from '../../utils/swal'
import { formatCurrency } from '../../utils/formatters'

const payments = ref([])
const loading = ref(false)
const error = ref(null)
const currentPage = ref(1)
const pageSize = ref(10)
const total = ref(0)
const exporting = ref(false)
const revenueSummary = ref({ today: 0, week: 0, month: 0, total: 0 })
const chartsLoading = ref({
  revenue: false,
  success: false,
  topup: false
})
const revenueChartData = ref(null)
const successChartData = ref(null)
const topupChartData = ref(null)

const filters = ref({
  status: '',
  paymentType: '',
  startDate: '',
  endDate: ''
})

const columns = [
  { key: 'id', label: 'ID' },
  { key: 'amount', label: 'Amount' },
  { key: 'status', label: 'Status' },
  { key: 'payment_type', label: 'Type' },
  { key: 'phone_number', label: 'Phone' },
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

const successChartOptions = {
  chart: { type: 'donut' },
  labels: ['Success', 'Failed', 'Pending'],
  colors: ['#198754', '#dc3545', '#ffc107'],
  legend: { position: 'bottom' }
}

const topupChartOptions = {
  chart: {
    type: 'area',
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
  colors: ['#F7941D'],
  fill: {
    type: 'gradient',
    gradient: {
      shadeIntensity: 1,
      opacityFrom: 0.7,
      opacityTo: 0.3
    }
  }
}

async function loadPayments() {
  loading.value = true
  error.value = null
  
  try {
    const result = await fetchPayments({
      page: currentPage.value,
      pageSize: pageSize.value,
      status: filters.value.status || null,
      paymentType: filters.value.paymentType || null,
      startDate: filters.value.startDate || null,
      endDate: filters.value.endDate || null
    })
    payments.value = result.data
    total.value = result.total
  } catch (err) {
    error.value = err.message || 'Failed to load payments'
  } finally {
    loading.value = false
  }
}

async function loadCharts() {
  const endDate = new Date().toISOString()
  const startDate = new Date(Date.now() - 30 * 24 * 60 * 60 * 1000).toISOString()
  
  // Revenue chart
  chartsLoading.value.revenue = true
  try {
    const revenueData = await getRevenueByDay(startDate, endDate)
    revenueChartData.value = [{
      name: 'Revenue',
      data: revenueData.map(item => [new Date(item.date).getTime(), item.amount])
    }]
  } catch (err) {
    console.error('Error loading revenue chart:', err)
  } finally {
    chartsLoading.value.revenue = false
  }
  
  // Success ratio chart
  chartsLoading.value.success = true
  try {
    const ratio = await getPaymentSuccessRatio(startDate, endDate)
    successChartData.value = {
      series: [ratio.successful, ratio.failed, ratio.pending]
    }
  } catch (err) {
    console.error('Error loading success chart:', err)
  } finally {
    chartsLoading.value.success = false
  }
  
  // Top-up chart
  chartsLoading.value.topup = true
  try {
    const topupData = await getWalletTopupGrowth(startDate, endDate)
    topupChartData.value = [{
      name: 'Top-ups',
      data: topupData.map(item => [new Date(item.date).getTime(), item.amount])
    }]
  } catch (err) {
    console.error('Error loading topup chart:', err)
  } finally {
    chartsLoading.value.topup = false
  }
}

async function loadRevenueSummary() {
  try {
    revenueSummary.value = await getRevenueSummary()
  } catch (err) {
    console.error('Error loading revenue summary:', err)
  }
}

function applyFilters() {
  currentPage.value = 1
  loadPayments()
}

function handlePageChange(page) {
  currentPage.value = page
  loadPayments()
}

function formatPaymentStatusLabel(status) {
  if (status === 'completed') return 'Successful'
  if (status === 'success') return 'Success'
  return status.charAt(0).toUpperCase() + status.slice(1)
}

function getStatusBadgeClass(status) {
  const map = {
    success: 'success',
    completed: 'success', // Treat "completed" as success
    failed: 'danger',
    pending: 'warning'
  }
  return map[status] || 'secondary'
}

async function exportToCSV() {
  exporting.value = true
  try {
    const csv = await exportPaymentsToCSV(filters.value)
    const blob = new Blob([csv], { type: 'text/csv' })
    const url = window.URL.createObjectURL(blob)
    const a = document.createElement('a')
    a.href = url
    a.download = `payments-${new Date().toISOString().split('T')[0]}.csv`
    a.click()
    window.URL.revokeObjectURL(url)
    showSuccess('Export successful', 'Payments data has been exported to CSV')
  } catch (err) {
    showError('Failed to export', err.message)
  } finally {
    exporting.value = false
  }
}

onMounted(() => {
  loadPayments()
  loadCharts()
  loadRevenueSummary()
})
</script>

