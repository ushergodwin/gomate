<template>
  <AdminLayout>
    <div class="d-flex justify-content-between align-items-center mb-4">
      <h2>Passengers Management</h2>
      <button class="btn btn-primary" @click="exportToCSV" :disabled="exporting">
        <span v-if="exporting" class="spinner-border spinner-border-sm me-2" role="status"></span>
        <i v-else class="fas fa-download me-2"></i>{{ exporting ? 'Exporting...' : 'Export CSV' }}
      </button>
    </div>

    <DataTable
      title="All Passengers"
      :columns="columns"
      :data="passengers"
      :loading="loading"
      :error="error"
      :pagination="true"
      :current-page="currentPage"
      :page-size="pageSize"
      :total="total"
      searchable
      :actions="actions"
      @search="handleSearch"
      @page-change="handlePageChange"
      @action="handleAction"
    >
      <template #cell-user="{ row }">
        <span v-if="row.user">
          {{ row.user.first_name }} {{ row.user.last_name }}
        </span>
      </template>
      <template #cell-rating="{ row }">
        {{ row.rating ? row.rating.toFixed(1) + ' ⭐' : 'N/A' }}
      </template>
    </DataTable>

    <!-- Passenger Detail Modal -->
    <div
      v-if="selectedPassenger"
      class="modal fade show"
      :class="{ 'd-block': showModal }"
      tabindex="-1"
      @click.self="closeModal"
    >
      <div class="modal-dialog modal-lg">
        <div class="modal-content">
          <div class="modal-header">
            <h5 class="modal-title">Passenger Details</h5>
            <button type="button" class="btn-close" @click="closeModal"></button>
          </div>
          <div class="modal-body">
            <div v-if="loadingDetails" class="text-center py-3">
              <div class="spinner-border" role="status"></div>
            </div>
            <div v-else>
              <div class="row mb-3">
                <div class="col-md-6">
                  <strong>Name:</strong>
                  <span v-if="selectedPassenger.user">
                    {{ selectedPassenger.user.first_name }} {{ selectedPassenger.user.last_name }}
                  </span>
                </div>
                <div class="col-md-6">
                  <strong>Rating:</strong> {{ selectedPassenger.rating ? selectedPassenger.rating.toFixed(1) + ' ⭐' : 'N/A' }}
                </div>
              </div>
              <div class="row mb-3">
                <div class="col-md-6">
                  <strong>Email:</strong>
                  <span v-if="selectedPassenger.user">{{ selectedPassenger.user.email }}</span>
                </div>
                <div class="col-md-6">
                  <strong>Phone:</strong>
                  <span v-if="selectedPassenger.user">{{ selectedPassenger.user.phone_number }}</span>
                </div>
              </div>
              <div v-if="wallet" class="row mb-3">
                <div class="col-md-6">
                  <strong>Wallet Balance:</strong> {{ formatCurrency(wallet.balance) }}
                </div>
              </div>
            </div>
          </div>
        </div>
      </div>
    </div>
    <div v-if="showModal" class="modal-backdrop fade show" @click="closeModal"></div>
  </AdminLayout>
</template>

<script setup>
import { ref, onMounted } from 'vue'
import AdminLayout from '../../layouts/AdminLayout.vue'
import DataTable from '../../components/DataTable.vue'
import { fetchPassengers, fetchPassengerById, getPassengerWallet, exportPassengersToCSV } from '../../api/passengers'
import { formatCurrency } from '../../utils/formatters'
import { showSuccess, showError } from '../../utils/swal'

const passengers = ref([])
const loading = ref(false)
const error = ref(null)
const currentPage = ref(1)
const pageSize = ref(10)
const total = ref(0)
const searchTerm = ref('')
const selectedPassenger = ref(null)
const wallet = ref(null)
const showModal = ref(false)
const loadingDetails = ref(false)
const exporting = ref(false)

const columns = [
  { key: 'id', label: 'ID' },
  { key: 'user', label: 'Name' },
  { key: 'rating', label: 'Rating' },
  { key: 'created_at', label: 'Created', format: 'date' }
]

const actions = [
  { key: 'view', label: 'View', icon: 'fas fa-eye', class: 'btn-outline-primary' }
]

async function loadPassengers() {
  loading.value = true
  error.value = null
  
  try {
    const result = await fetchPassengers(currentPage.value, pageSize.value, searchTerm.value)
    passengers.value = result.data
    total.value = result.total
  } catch (err) {
    error.value = err.message || 'Failed to load passengers'
  } finally {
    loading.value = false
  }
}

function handleSearch(term) {
  searchTerm.value = term
  currentPage.value = 1
  loadPassengers()
}

function handlePageChange(page) {
  currentPage.value = page
  loadPassengers()
}

async function handleAction(action, row) {
  if (action === 'view') {
    loadingDetails.value = true
    showModal.value = true
    
    try {
      const [passenger, walletData] = await Promise.all([
        fetchPassengerById(row.id),
        getPassengerWallet(row.id)
      ])
      selectedPassenger.value = passenger
      wallet.value = walletData
    } catch (err) {
      showError('Failed to load passenger details', err.message)
    } finally {
      loadingDetails.value = false
    }
  }
}

function closeModal() {
  showModal.value = false
  selectedPassenger.value = null
  wallet.value = null
}

async function exportToCSV() {
  exporting.value = true
  try {
    const csv = await exportPassengersToCSV()
    const blob = new Blob([csv], { type: 'text/csv' })
    const url = window.URL.createObjectURL(blob)
    const a = document.createElement('a')
    a.href = url
    a.download = `passengers-${new Date().toISOString().split('T')[0]}.csv`
    a.click()
    window.URL.revokeObjectURL(url)
    showSuccess('Export successful', 'Passengers data has been exported to CSV')
  } catch (err) {
    showError('Failed to export', err.message)
  } finally {
    exporting.value = false
  }
}

onMounted(() => {
  loadPassengers()
})
</script>

