<template>
  <AdminLayout>
    <div class="d-flex justify-content-between align-items-center mb-4">
      <h2>Wallets Management</h2>
      <div>
        <button class="btn btn-primary me-2" @click="handleExportWallets" :disabled="exportingWallets">
          <span v-if="exportingWallets" class="spinner-border spinner-border-sm me-2" role="status"></span>
          <i v-else class="fas fa-download me-2"></i>{{ exportingWallets ? 'Exporting...' : 'Export Wallets' }}
        </button>
      </div>
    </div>

    <DataTable
      title="All Wallets"
      :columns="columns"
      :data="wallets"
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
      <template #cell-user_name="{ row }">
        {{ getUserName(row) }}
      </template>
      <template #cell-owner_type="{ row }">
        <span class="badge" :class="getOwnerTypeBadgeClass(row)">
          {{ getWalletOwnerType(row) }}
        </span>
      </template>
      <template #cell-balance="{ value }">
        {{ formatCurrency(value) }}
      </template>
      <template #cell-is_active="{ value }">
        <span :class="`badge bg-${value ? 'success' : 'danger'}`">
          {{ value ? 'Active' : 'Inactive' }}
        </span>
      </template>
    </DataTable>

    <!-- Wallet Detail Modal -->
    <div
      v-if="selectedWallet"
      class="modal fade show"
      :class="{ 'd-block': showModal }"
      tabindex="-1"
      @click.self="closeModal"
    >
      <div class="modal-dialog modal-xl">
        <div class="modal-content">
          <div class="modal-header">
            <h5 class="modal-title">Wallet Details</h5>
            <button type="button" class="btn-close" @click="closeModal"></button>
          </div>
          <div class="modal-body">
            <div v-if="loadingDetails" class="text-center py-5">
              <div class="spinner-border" role="status"></div>
              <p class="mt-2">Loading wallet details...</p>
            </div>
            <div v-else>
              <!-- Wallet Information -->
              <div class="card mb-4">
                <div class="card-header bg-primary text-white">
                  <h6 class="mb-0">Wallet Information</h6>
                </div>
                <div class="card-body">
                  <div class="row g-3">
                    <div class="col-md-3">
                      <strong>Wallet ID:</strong> {{ selectedWallet.id }}
                    </div>
                    <div class="col-md-3">
                      <strong>Owner:</strong> {{ getUserName(selectedWallet) }}
                    </div>
                    <div class="col-md-3">
                      <strong>Type:</strong>
                      <span class="badge ms-2" :class="getOwnerTypeBadgeClass(selectedWallet)">
                        {{ getWalletOwnerType(selectedWallet) }}
                      </span>
                    </div>
                    <div class="col-md-3">
                      <strong>Status:</strong>
                      <span :class="`badge ms-2 bg-${selectedWallet.is_active ? 'success' : 'danger'}`">
                        {{ selectedWallet.is_active ? 'Active' : 'Inactive' }}
                      </span>
                    </div>
                    <div class="col-md-4">
                      <strong>Balance:</strong>
                      <span class="fs-5 fw-bold text-success ms-2">
                        {{ formatCurrency(selectedWallet.balance) }}
                      </span>
                    </div>
                    <div class="col-md-4">
                      <strong>Email:</strong> {{ getUserEmail(selectedWallet) }}
                    </div>
                    <div class="col-md-4">
                      <strong>Created:</strong> {{ formatDate(selectedWallet.created_at) }}
                    </div>
                    <div class="col-md-4">
                      <strong>Last Updated:</strong> {{ formatDate(selectedWallet.updated_at) }}
                    </div>
                  </div>
                </div>
              </div>

              <!-- View Transactions Button -->
              <div class="card">
                <div class="card-body text-center">
                  <button class="btn btn-primary btn-lg" @click="viewTransactions">
                    <i class="fas fa-list me-2"></i>View All Transactions
                  </button>
                  <p class="text-muted mt-2 mb-0">View, filter, and export all wallet transactions</p>
                </div>
              </div>
            </div>
          </div>
          <div class="modal-footer">
            <button type="button" class="btn btn-secondary" @click="closeModal">Close</button>
          </div>
        </div>
      </div>
    </div>
    <div v-if="showModal" class="modal-backdrop fade show" @click="closeModal"></div>
  </AdminLayout>
</template>

<script setup>
import { ref, onMounted } from 'vue'
import { useRouter } from 'vue-router'
import AdminLayout from '../../layouts/AdminLayout.vue'
import DataTable from '../../components/DataTable.vue'
import { fetchWallets, fetchWalletById, getUserName, getUserEmail, getWalletOwnerType, exportWalletsToCSV } from '../../api/wallets'
import { formatCurrency, formatDate } from '../../utils/formatters'
import { showSuccess, showError } from '../../utils/swal'

const router = useRouter()

const wallets = ref([])
const loading = ref(false)
const error = ref(null)
const currentPage = ref(1)
const pageSize = ref(10)
const total = ref(0)
const searchTerm = ref('')
const selectedWallet = ref(null)
const showModal = ref(false)
const loadingDetails = ref(false)
const exportingWallets = ref(false)

const columns = [
  { key: 'id', label: 'ID' },
  { key: 'user_name', label: 'User Name' },
  { key: 'owner_type', label: 'Owner Type' },
  { key: 'balance', label: 'Balance' },
  { key: 'is_active', label: 'Status' },
  { key: 'created_at', label: 'Created', format: 'date' }
]

const actions = [
  { key: 'view', label: 'View', icon: 'fas fa-eye', class: 'btn-outline-primary' },
  { key: 'transactions', label: 'Transactions', icon: 'fas fa-list', class: 'btn-outline-info' }
]

async function loadWallets() {
  loading.value = true
  error.value = null
  
  try {
    const result = await fetchWallets(currentPage.value, pageSize.value, searchTerm.value)
    wallets.value = result.data
    total.value = result.total
  } catch (err) {
    error.value = err.message || 'Failed to load wallets'
  } finally {
    loading.value = false
  }
}

function handleSearch(term) {
  searchTerm.value = term
  currentPage.value = 1
  loadWallets()
}

function handlePageChange(page) {
  currentPage.value = page
  loadWallets()
}

async function handleAction(action, row) {
  if (action === 'view') {
    loadingDetails.value = true
    showModal.value = true
    
    try {
      const wallet = await fetchWalletById(row.id)
      selectedWallet.value = wallet
    } catch (err) {
      showError('Failed to load wallet details', err.message)
    } finally {
      loadingDetails.value = false
    }
  } else if (action === 'transactions') {
    router.push(`/wallets/${row.id}/transactions`)
  }
}

function closeModal() {
  showModal.value = false
  selectedWallet.value = null
}

function viewTransactions() {
  if (selectedWallet.value) {
    router.push(`/wallets/${selectedWallet.value.id}/transactions`)
  }
}

function getOwnerTypeBadgeClass(wallet) {
  if (wallet.driver_id) return 'bg-primary'
  if (wallet.passenger_id) return 'bg-info'
  return 'bg-secondary'
}


async function handleExportWallets() {
  exportingWallets.value = true
  try {
    const csv = await exportWalletsToCSV()
    const blob = new Blob([csv], { type: 'text/csv' })
    const url = window.URL.createObjectURL(blob)
    const a = document.createElement('a')
    a.href = url
    a.download = `wallets-${new Date().toISOString().split('T')[0]}.csv`
    a.click()
    window.URL.revokeObjectURL(url)
    showSuccess('Export successful', 'Wallets data has been exported to CSV')
  } catch (err) {
    showError('Failed to export', err.message)
  } finally {
    exportingWallets.value = false
  }
}


onMounted(() => {
  loadWallets()
})
</script>

<style scoped>
.table th {
  background-color: #f8f9fa;
  font-weight: 600;
}
</style>

