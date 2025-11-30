<template>
  <AdminLayout>
    <div class="withdrawal-requests-page">
    <div class="d-flex justify-content-between align-items-center mb-4">
      <h2>Withdrawal Requests</h2>
      <div class="d-flex gap-2">
        <select v-model="statusFilter" class="form-select" style="width: auto;">
          <option value="">All Status</option>
          <option value="pending">Pending</option>
          <option value="approved">Approved</option>
          <option value="rejected">Rejected</option>
          <option value="completed">Completed</option>
        </select>
        <button class="btn btn-primary" @click="loadRequests">
          <i class="fas fa-sync-alt" :class="{ 'fa-spin': loading }"></i>
        </button>
      </div>
    </div>

    <!-- Stats Cards -->
    <div class="row mb-4">
      <div class="col-md-3">
        <div class="card text-center">
          <div class="card-body">
            <h5 class="text-muted mb-2">Pending</h5>
            <h3 class="text-warning">{{ stats.pending }}</h3>
          </div>
        </div>
      </div>
      <div class="col-md-3">
        <div class="card text-center">
          <div class="card-body">
            <h5 class="text-muted mb-2">Approved</h5>
            <h3 class="text-info">{{ stats.approved }}</h3>
          </div>
        </div>
      </div>
      <div class="col-md-3">
        <div class="card text-center">
          <div class="card-body">
            <h5 class="text-muted mb-2">Completed</h5>
            <h3 class="text-success">{{ stats.completed }}</h3>
          </div>
        </div>
      </div>
      <div class="col-md-3">
        <div class="card text-center">
          <div class="card-body">
            <h5 class="text-muted mb-2">Total Amount</h5>
            <h3 class="text-primary">{{ formatCurrency(totalAmount) }}</h3>
          </div>
        </div>
      </div>
    </div>

    <!-- Requests Table -->
    <div class="card">
      <div class="card-body">
        <div v-if="loading" class="text-center py-5">
          <div class="spinner-border text-primary" role="status">
            <span class="visually-hidden">Loading...</span>
          </div>
        </div>

        <div v-else-if="requests.length === 0" class="text-center py-5">
          <p class="text-muted">No withdrawal requests found</p>
        </div>

        <div v-else class="table-responsive">
          <table class="table table-hover">
            <thead>
              <tr>
                <th>ID</th>
                <th>User</th>
                <th>Amount</th>
                <th>Status</th>
                <th>Requested</th>
                <th>Processed By</th>
                <th>Actions</th>
              </tr>
            </thead>
            <tbody>
              <tr v-for="request in requests" :key="request.id">
                <td>#{{ request.id }}</td>
                <td>
                  <div v-if="request.user">
                    <strong>{{ request.user.first_name }} {{ request.user.last_name }}</strong><br>
                    <small class="text-muted">{{ request.user.email }}</small>
                  </div>
                  <span v-else class="text-muted">N/A</span>
                </td>
                <td>
                  <strong>{{ formatCurrency(request.amount) }}</strong>
                </td>
                <td>
                  <span :class="getStatusBadgeClass(request.status)">
                    {{ formatStatus(request.status) }}
                  </span>
                </td>
                <td>{{ formatDate(request.requested_at) }}</td>
                <td>
                  <span v-if="request.admin">
                    {{ request.admin.first_name }} {{ request.admin.last_name }}
                  </span>
                  <span v-else class="text-muted">-</span>
                </td>
                <td>
                  <div class="btn-group btn-group-sm">
                    <button
                      v-if="request.status === 'pending'"
                      class="btn btn-success"
                      @click="handleApprove(request)"
                      :disabled="processing"
                    >
                      <i class="fas fa-check"></i> Approve
                    </button>
                    <button
                      v-if="request.status === 'pending'"
                      class="btn btn-danger"
                      @click="handleReject(request)"
                      :disabled="processing"
                    >
                      <i class="fas fa-times"></i> Reject
                    </button>
                    <button
                      v-if="request.status === 'approved'"
                      class="btn btn-primary"
                      @click="handleComplete(request)"
                      :disabled="processing"
                    >
                      <i class="fas fa-check-circle"></i> Complete
                    </button>
                    <button
                      class="btn btn-outline-secondary"
                      @click="viewDetails(request)"
                    >
                      <i class="fas fa-eye"></i>
                    </button>
                  </div>
                </td>
              </tr>
            </tbody>
          </table>
        </div>
      </div>
    </div>

    <!-- Details Modal -->
    <div
      v-if="selectedRequest"
      class="modal fade show"
      :class="{ 'd-block': showModal }"
      tabindex="-1"
      @click.self="closeModal"
    >
      <div class="modal-dialog modal-lg">
        <div class="modal-content">
          <div class="modal-header">
            <h5 class="modal-title">Withdrawal Request Details</h5>
            <button type="button" class="btn-close" @click="closeModal"></button>
          </div>
          <div class="modal-body">
            <div v-if="selectedRequest">
              <div class="row mb-3">
                <div class="col-md-6">
                  <strong>Request ID:</strong> #{{ selectedRequest.id }}
                </div>
                <div class="col-md-6">
                  <strong>Status:</strong>
                  <span :class="getStatusBadgeClass(selectedRequest.status)" class="ms-2">
                    {{ formatStatus(selectedRequest.status) }}
                  </span>
                </div>
              </div>
              <div class="row mb-3">
                <div class="col-md-6">
                  <strong>Amount:</strong> {{ formatCurrency(selectedRequest.amount) }}
                </div>
                <div class="col-md-6">
                  <strong>Requested At:</strong> {{ formatDate(selectedRequest.requested_at) }}
                </div>
              </div>
              <div class="row mb-3" v-if="selectedRequest.processed_at">
                <div class="col-md-6">
                  <strong>Processed At:</strong> {{ formatDate(selectedRequest.processed_at) }}
                </div>
                <div class="col-md-6" v-if="selectedRequest.admin">
                  <strong>Processed By:</strong>
                  {{ selectedRequest.admin.first_name }} {{ selectedRequest.admin.last_name }}
                </div>
              </div>
              <div class="mb-3" v-if="selectedRequest.user">
                <strong>User:</strong><br>
                {{ selectedRequest.user.first_name }} {{ selectedRequest.user.last_name }}<br>
                <small class="text-muted">{{ selectedRequest.user.email }}</small><br>
                <small class="text-muted">{{ selectedRequest.user.phone_number }}</small>
              </div>
              <div class="mb-3" v-if="selectedRequest.wallet">
                <strong>Wallet Balance:</strong> {{ formatCurrency(selectedRequest.wallet.balance) }}
              </div>
              <div class="mb-3" v-if="selectedRequest.admin_notes">
                <strong>Admin Notes:</strong>
                <p class="mt-2">{{ selectedRequest.admin_notes }}</p>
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
  </div>
  </AdminLayout>
</template>

<script setup>
import { ref, onMounted, computed } from 'vue'
import AdminLayout from '../../layouts/AdminLayout.vue'
import {
  fetchWithdrawalRequests,
  approveWithdrawalRequest,
  rejectWithdrawalRequest,
  completeWithdrawalRequest
} from '../../api/withdrawalRequests'
import { useAuthStore } from '../../store/auth'
import { showConfirm, showSuccess, showError, showInfo } from '../../utils/swal'

const authStore = useAuthStore()
const requests = ref([])
const loading = ref(false)
const processing = ref(false)
const statusFilter = ref('')
const selectedRequest = ref(null)
const showModal = ref(false)

const stats = computed(() => {
  const filtered = statusFilter.value
    ? requests.value.filter(r => r.status === statusFilter.value)
    : requests.value

  return {
    pending: filtered.filter(r => r.status === 'pending').length,
    approved: filtered.filter(r => r.status === 'approved').length,
    completed: filtered.filter(r => r.status === 'completed').length,
    rejected: filtered.filter(r => r.status === 'rejected').length
  }
})

const totalAmount = computed(() => {
  const filtered = statusFilter.value
    ? requests.value.filter(r => r.status === statusFilter.value)
    : requests.value
  return filtered.reduce((sum, r) => sum + parseFloat(r.amount || 0), 0)
})

async function loadRequests() {
  loading.value = true
  try {
    const data = await fetchWithdrawalRequests({
      status: statusFilter.value || null
    })
    requests.value = data
  } catch (error) {
    console.error('Error loading requests:', error)
    showError('Failed to load withdrawal requests')
  } finally {
    loading.value = false
  }
}

async function handleApprove(request) {
  const result = await showConfirm(
    'Approve Withdrawal Request',
    `Are you sure you want to approve withdrawal request #${request.id} for ${formatCurrency(request.amount)}?`,
    'Approve',
    'Cancel'
  )

  if (!result.isConfirmed) return

  processing.value = true
  try {
    await approveWithdrawalRequest(request.id, authStore.user.id)
    showSuccess('Withdrawal request approved successfully')
    await loadRequests()
  } catch (error) {
    console.error('Error approving request:', error)
    showError(error.message || 'Failed to approve withdrawal request')
  } finally {
    processing.value = false
  }
}

async function handleReject(request) {
  const result = await showConfirm(
    'Reject Withdrawal Request',
    `Are you sure you want to reject withdrawal request #${request.id}?`,
    'Reject',
    'Cancel'
  )

  if (!result.isConfirmed) return

  processing.value = true
  try {
    await rejectWithdrawalRequest(request.id, authStore.user.id)
    showSuccess('Withdrawal request rejected')
    await loadRequests()
  } catch (error) {
    console.error('Error rejecting request:', error)
    showError(error.message || 'Failed to reject withdrawal request')
  } finally {
    processing.value = false
  }
}

async function handleComplete(request) {
  const result = await showConfirm(
    'Complete Withdrawal Request',
    `This will deduct ${formatCurrency(request.amount)} from the user's wallet. Are you sure?`,
    'Complete',
    'Cancel'
  )

  if (!result.isConfirmed) return

  processing.value = true
  try {
    await completeWithdrawalRequest(request.id)
    showSuccess('Withdrawal request completed successfully')
    await loadRequests()
  } catch (error) {
    console.error('Error completing request:', error)
    showError(error.message || 'Failed to complete withdrawal request')
  } finally {
    processing.value = false
  }
}

function viewDetails(request) {
  selectedRequest.value = request
  showModal.value = true
}

function closeModal() {
  showModal.value = false
  selectedRequest.value = null
}

function formatCurrency(amount) {
  return new Intl.NumberFormat('en-UG', {
    style: 'currency',
    currency: 'UGX',
    minimumFractionDigits: 0
  }).format(amount || 0)
}

function formatDate(dateString) {
  if (!dateString) return '-'
  return new Date(dateString).toLocaleString('en-US', {
    year: 'numeric',
    month: 'short',
    day: 'numeric',
    hour: '2-digit',
    minute: '2-digit'
  })
}

function formatStatus(status) {
  const statusMap = {
    pending: 'Pending',
    approved: 'Approved',
    rejected: 'Rejected',
    completed: 'Completed'
  }
  return statusMap[status] || status
}

function getStatusBadgeClass(status) {
  const classMap = {
    pending: 'badge bg-warning',
    approved: 'badge bg-info',
    rejected: 'badge bg-danger',
    completed: 'badge bg-success'
  }
  return classMap[status] || 'badge bg-secondary'
}

onMounted(() => {
  loadRequests()
})
</script>

<style scoped>
.withdrawal-requests-page {
  padding: 0;
}

.modal-backdrop {
  background-color: rgba(0, 0, 0, 0.5);
}
</style>

