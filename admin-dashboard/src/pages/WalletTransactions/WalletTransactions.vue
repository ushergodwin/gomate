<template>
  <AdminLayout>
    <div class="d-flex justify-content-between align-items-center mb-4">
      <div>
        <button class="btn btn-link text-decoration-none p-0 mb-2" @click="goBack">
          <i class="fas fa-arrow-left me-2"></i>Back to Wallets
        </button>
        <h2 class="mb-0">Wallet Transactions</h2>
        <p class="text-muted mb-0" v-if="wallet">
          Wallet ID: {{ wallet.id }} | Owner: {{ getUserName(wallet) }} | Balance: {{ formatCurrency(wallet.balance) }}
        </p>
      </div>
      <button class="btn btn-primary" @click="exportToCSV" :disabled="exporting">
        <span v-if="exporting" class="spinner-border spinner-border-sm me-2" role="status"></span>
        <i v-else class="fas fa-download me-2"></i>{{ exporting ? 'Exporting...' : 'Export CSV' }}
      </button>
    </div>

    <!-- Filters -->
    <div class="card shadow-sm mb-4">
      <div class="card-body">
        <div class="row g-3">
          <div class="col-md-3">
            <label class="form-label">Transaction Type</label>
            <select v-model="filters.type" class="form-select" @change="applyFilters">
              <option value="">All Types</option>
              <option value="deposit">Deposit</option>
              <option value="withdrawal">Withdrawal</option>
              <option value="transfer">Transfer</option>
              <option value="payment">Payment</option>
              <option value="credit">Credit</option>
              <option value="service_fee">Service Fee</option>
              <option value="refund">Refund</option>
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
          <div class="col-md-3 d-flex align-items-end">
            <button class="btn btn-outline-secondary w-100" @click="clearFilters">
              <i class="fas fa-times me-2"></i>Clear Filters
            </button>
          </div>
        </div>
      </div>
    </div>

    <!-- Transactions Table -->
    <div class="card shadow-sm">
      <div class="card-header bg-white">
        <h5 class="mb-0">Transactions ({{ total }} total)</h5>
      </div>
      <div class="card-body p-0">
        <div v-if="loading" class="text-center py-5">
          <div class="spinner-border" role="status"></div>
          <p class="mt-2">Loading transactions...</p>
        </div>
        <div v-else-if="error" class="alert alert-danger m-3">
          {{ error }}
        </div>
        <div v-else-if="transactions.length === 0" class="text-center py-5 text-muted">
          <i class="fas fa-inbox fa-3x mb-3"></i>
          <p>No transactions found</p>
        </div>
        <div v-else class="table-responsive">
          <table class="table table-hover mb-0">
            <thead>
              <tr>
                <th>ID</th>
                <th>Type</th>
                <th>Amount</th>
                <th>Balance Before</th>
                <th>Balance After</th>
                <th>Description</th>
                <th>Reference</th>
                <th>Date</th>
              </tr>
            </thead>
            <tbody>
              <tr v-for="txn in transactions" :key="txn.id">
                <td>{{ txn.id }}</td>
                <td>
                  <span class="badge" :class="getTransactionTypeBadgeClass(txn.type)">
                    {{ formatTransactionType(txn.type) }}
                  </span>
                </td>
                <td :class="getAmountClass(txn.type)">
                  {{ isDebitTransaction(txn.type) ? '-' : '+' }}
                  {{ formatCurrency(Math.abs(txn.amount)) }}
                </td>
                <td>{{ formatCurrency(txn.balance_before) }}</td>
                <td class="fw-bold">{{ formatCurrency(txn.balance_after) }}</td>
                <td>{{ txn.description || 'N/A' }}</td>
                <td>
                  <span v-if="txn.reference" class="badge bg-info">{{ txn.reference }}</span>
                  <span v-else class="text-muted">-</span>
                </td>
                <td>{{ formatDate(txn.created_at) }}</td>
              </tr>
            </tbody>
          </table>
        </div>
      </div>
      <div v-if="total > pageSize" class="card-footer bg-white border-top">
        <div class="d-flex justify-content-between align-items-center">
          <div class="text-muted">
            Showing {{ (currentPage - 1) * pageSize + 1 }} to
            {{ Math.min(currentPage * pageSize, total) }} of {{ total }} entries
          </div>
          <nav>
            <ul class="pagination pagination-sm mb-0">
              <li class="page-item" :class="{ disabled: currentPage === 1 }">
                <button class="page-link" @click="goToPage(currentPage - 1)" :disabled="currentPage === 1">
                  Previous
                </button>
              </li>
              <li class="page-item" v-for="page in totalPages" :key="page" :class="{ active: page === currentPage }">
                <button class="page-link" @click="goToPage(page)">{{ page }}</button>
              </li>
              <li class="page-item" :class="{ disabled: currentPage === totalPages }">
                <button class="page-link" @click="goToPage(currentPage + 1)" :disabled="currentPage === totalPages">
                  Next
                </button>
              </li>
            </ul>
          </nav>
        </div>
      </div>
    </div>
  </AdminLayout>
</template>

<script setup>
import { ref, onMounted, computed } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import AdminLayout from '../../layouts/AdminLayout.vue'
import { fetchWalletById, getWalletTransactionsWithFilters, getUserName, exportWalletTransactionsToCSV } from '../../api/wallets'
import { formatCurrency, formatDate } from '../../utils/formatters'
import { showSuccess, showError } from '../../utils/swal'

const route = useRoute()
const router = useRouter()

const wallet = ref(null)
const transactions = ref([])
const loading = ref(false)
const error = ref(null)
const currentPage = ref(1)
const pageSize = ref(50)
const total = ref(0)
const exporting = ref(false)

const filters = ref({
  type: '',
  startDate: '',
  endDate: ''
})

const totalPages = computed(() => Math.ceil(total.value / pageSize.value))

async function loadWallet() {
  const walletId = parseInt(route.params.walletId)
  if (!walletId) {
    error.value = 'Invalid wallet ID'
    return
  }

  loading.value = true
  error.value = null

  try {
    wallet.value = await fetchWalletById(walletId)
  } catch (err) {
    error.value = err.message || 'Failed to load wallet'
  } finally {
    loading.value = false
  }
}

async function loadTransactions() {
  if (!wallet.value) return

  loading.value = true
  error.value = null

  try {
    // Build query parameters
    const queryParams = {
      walletId: wallet.value.id,
      page: currentPage.value,
      pageSize: pageSize.value,
      type: filters.value.type || null,
      startDate: filters.value.startDate || null,
      endDate: filters.value.endDate || null
    }

    // Fetch transactions with filters
    const result = await getWalletTransactionsWithFilters(queryParams)
    transactions.value = result.data
    total.value = result.total
  } catch (err) {
    error.value = err.message || 'Failed to load transactions'
  } finally {
    loading.value = false
  }
}


function applyFilters() {
  currentPage.value = 1
  loadTransactions()
}

function clearFilters() {
  filters.value = {
    type: '',
    startDate: '',
    endDate: ''
  }
  applyFilters()
}

function goToPage(page) {
  if (page >= 1 && page <= totalPages.value) {
    currentPage.value = page
    loadTransactions()
    window.scrollTo({ top: 0, behavior: 'smooth' })
  }
}

function goBack() {
  router.push('/wallets')
}

function getTransactionTypeBadgeClass(type) {
  const map = {
    deposit: 'bg-success',
    withdrawal: 'bg-danger',
    transfer: 'bg-warning',
    payment: 'bg-danger',
    credit: 'bg-success',
    service_fee: 'bg-secondary',
    refund: 'bg-info'
  }
  return map[type] || 'bg-secondary'
}

function isDebitTransaction(type) {
  return type === 'withdrawal' || type === 'payment'
}

function getAmountClass(type) {
  if (isDebitTransaction(type)) {
    return 'text-danger'
  }
  return 'text-success'
}

function formatTransactionType(type) {
  return type.split('_').map(word => word.charAt(0).toUpperCase() + word.slice(1)).join(' ')
}

async function exportToCSV() {
  if (!wallet.value) {
    showError('No wallet loaded', 'Please wait for wallet to load')
    return
  }

  exporting.value = true
  try {
    // Export with current filters applied
    const csv = await exportWalletTransactionsToCSV(wallet.value.id, filters.value)
    const blob = new Blob([csv], { type: 'text/csv' })
    const url = window.URL.createObjectURL(blob)
    const a = document.createElement('a')
    a.href = url
    a.download = `wallet-${wallet.value.id}-transactions-${new Date().toISOString().split('T')[0]}.csv`
    a.click()
    window.URL.revokeObjectURL(url)
    showSuccess('Export successful', 'Wallet transactions have been exported to CSV')
  } catch (err) {
    showError('Failed to export', err.message)
  } finally {
    exporting.value = false
  }
}

onMounted(async () => {
  await loadWallet()
  await loadTransactions()
})
</script>

<style scoped>
.table th {
  background-color: #f8f9fa;
  font-weight: 600;
}
</style>

