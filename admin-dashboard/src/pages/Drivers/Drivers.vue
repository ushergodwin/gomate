<template>
  <AdminLayout>
    <div class="d-flex justify-content-between align-items-center mb-4">
      <h2>Drivers Management</h2>
      <button class="btn btn-primary" @click="exportToCSV" :disabled="exporting">
        <span v-if="exporting" class="spinner-border spinner-border-sm me-2" role="status"></span>
        <i v-else class="fas fa-download me-2"></i>{{ exporting ? 'Exporting...' : 'Export CSV' }}
      </button>
    </div>

    <DataTable
      title="All Drivers"
      :columns="columns"
      :data="drivers"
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

    <!-- Driver Detail Modal -->
    <div
      v-if="selectedDriver"
      class="modal fade show"
      :class="{ 'd-block': showModal }"
      tabindex="-1"
      @click.self="closeModal"
    >
      <div class="modal-dialog modal-lg">
        <div class="modal-content">
          <div class="modal-header">
            <h5 class="modal-title">Driver Details</h5>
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
                  <span v-if="selectedDriver.user">
                    {{ selectedDriver.user.first_name }} {{ selectedDriver.user.last_name }}
                  </span>
                </div>
                <div class="col-md-6">
                  <strong>License:</strong> {{ selectedDriver.license_number }}
                </div>
              </div>
              <div class="row mb-3">
                <div class="col-md-6">
                  <strong>Email:</strong>
                  <span v-if="selectedDriver.user">{{ selectedDriver.user.email }}</span>
                </div>
                <div class="col-md-6">
                  <strong>Phone:</strong>
                  <span v-if="selectedDriver.user">{{ selectedDriver.user.phone_number }}</span>
                </div>
              </div>
              <div v-if="driverStats" class="row mb-3">
                <div class="col-md-4">
                  <strong>Completed Trips:</strong> {{ driverStats.completedTrips }}
                </div>
                <div class="col-md-4">
                  <strong>Average Rating:</strong> {{ driverStats.averageRating }} ⭐
                </div>
                <div class="col-md-4">
                  <strong>Total Earnings:</strong> {{ formatCurrency(driverStats.totalEarnings) }}
                </div>
              </div>
              <div class="d-flex gap-2 mt-3">
                <button class="btn btn-sm btn-primary" @click="openEditModal">
                  <i class="fas fa-edit me-1"></i>Edit
                </button>
                <button class="btn btn-sm btn-success" @click="approveDriver">
                  <i class="fas fa-check me-1"></i>Approve
                </button>
                <button class="btn btn-sm btn-danger" @click="rejectDriver">
                  <i class="fas fa-times me-1"></i>Reject
                </button>
              </div>
            </div>
          </div>
        </div>
      </div>
    </div>

    <!-- Edit Driver Modal -->
    <div
      v-if="showEditModal"
      class="modal fade show d-block"
      tabindex="-1"
      @click.self="closeEditModal"
    >
      <div class="modal-dialog">
        <div class="modal-content">
          <div class="modal-header">
            <h5 class="modal-title">Edit Driver</h5>
            <button type="button" class="btn-close" @click="closeEditModal"></button>
          </div>
          <div class="modal-body">
            <form @submit.prevent="saveDriver">
              <div class="mb-3">
                <label class="form-label">License Number</label>
                <input v-model="editForm.licenseNumber" type="text" class="form-control" required />
              </div>
              <div class="mt-4">
                <button type="submit" class="btn btn-primary" :disabled="loadingDetails">
                  <span v-if="loadingDetails" class="spinner-border spinner-border-sm me-2"></span>
                  Save Changes
                </button>
                <button type="button" class="btn btn-secondary ms-2" @click="closeEditModal">Cancel</button>
              </div>
            </form>
          </div>
        </div>
      </div>
    </div>
    <div v-if="showModal || showEditModal" class="modal-backdrop fade show" @click="closeModal"></div>
  </AdminLayout>
</template>

<script setup>
import { ref, onMounted } from 'vue'
import AdminLayout from '../../layouts/AdminLayout.vue'
import DataTable from '../../components/DataTable.vue'
import { fetchDrivers, fetchDriverById, getDriverStats, exportDriversToCSV } from '../../api/drivers'
import { driverCrud } from '../../api/crud'
import { formatCurrency } from '../../utils/formatters'
import { showSuccess, showError, showConfirm } from '../../utils/swal'

const drivers = ref([])
const loading = ref(false)
const error = ref(null)
const currentPage = ref(1)
const pageSize = ref(10)
const total = ref(0)
const searchTerm = ref('')
const selectedDriver = ref(null)
const driverStats = ref(null)
const showModal = ref(false)
const showEditModal = ref(false)
const loadingDetails = ref(false)
const exporting = ref(false)
const editForm = ref({
  licenseNumber: ''
})

const columns = [
  { key: 'id', label: 'ID' },
  { key: 'user', label: 'Name' },
  { key: 'license_number', label: 'License' },
  { key: 'rating', label: 'Rating' },
  { key: 'created_at', label: 'Created', format: 'date' }
]

const actions = [
  { key: 'view', label: 'View', icon: 'fas fa-eye', class: 'btn-outline-primary' },
  { key: 'edit', label: 'Edit', icon: 'fas fa-edit', class: 'btn-outline-warning' },
  { key: 'approve', label: 'Approve', icon: 'fas fa-check', class: 'btn-outline-success' },
  { key: 'reject', label: 'Reject', icon: 'fas fa-times', class: 'btn-outline-danger' }
]

async function loadDrivers() {
  loading.value = true
  error.value = null
  
  try {
    const result = await fetchDrivers(currentPage.value, pageSize.value, searchTerm.value)
    drivers.value = result.data
    total.value = result.total
  } catch (err) {
    error.value = err.message || 'Failed to load drivers'
  } finally {
    loading.value = false
  }
}

function handleSearch(term) {
  searchTerm.value = term
  currentPage.value = 1
  loadDrivers()
}

function handlePageChange(page) {
  currentPage.value = page
  loadDrivers()
}

async function handleAction(action, row) {
  if (action === 'view') {
    loadingDetails.value = true
    showModal.value = true
    
    try {
      const [driver, stats] = await Promise.all([
        fetchDriverById(row.id),
        getDriverStats(row.id)
      ])
      selectedDriver.value = driver
      driverStats.value = stats
    } catch (err) {
      showError('Failed to load driver details', err.message)
    } finally {
      loadingDetails.value = false
    }
  } else if (action === 'edit') {
    selectedDriver.value = row
    editForm.value = {
      licenseNumber: row.license_number || ''
    }
    showEditModal.value = true
  } else if (action === 'approve') {
    const result = await showConfirm('Approve Driver', 'Are you sure you want to approve this driver?', 'Yes, approve', 'Cancel')
    if (result.isConfirmed) {
      try {
        await driverCrud.updateStatus(row.id, 'approved')
        await loadDrivers()
        showSuccess('Driver approved successfully')
      } catch (err) {
        showError('Failed to approve driver', err.message)
      }
    }
  } else if (action === 'reject') {
    const result = await showConfirm('Reject Driver', 'Are you sure you want to reject this driver?', 'Yes, reject', 'Cancel')
    if (result.isConfirmed) {
      try {
        await driverCrud.updateStatus(row.id, 'rejected')
        await loadDrivers()
        showSuccess('Driver rejected')
      } catch (err) {
        showError('Failed to reject driver', err.message)
      }
    }
  }
}

function closeModal() {
  showModal.value = false
  selectedDriver.value = null
  driverStats.value = null
}

function openEditModal() {
  if (selectedDriver.value) {
    editForm.value = {
      licenseNumber: selectedDriver.value.license_number || ''
    }
    showModal.value = false
    showEditModal.value = true
  }
}

function closeEditModal() {
  showEditModal.value = false
  selectedDriver.value = null
}

async function saveDriver() {
  if (!selectedDriver.value) return
  
  loadingDetails.value = true
  try {
    await driverCrud.update(selectedDriver.value.id, editForm.value)
    await loadDrivers()
    closeEditModal()
    showSuccess('Driver updated successfully')
  } catch (err) {
    showError('Failed to update driver', err.message)
  } finally {
    loadingDetails.value = false
  }
}

async function approveDriver() {
  if (!selectedDriver.value) return
  
  const result = await showConfirm('Approve Driver', 'Are you sure you want to approve this driver?', 'Yes, approve', 'Cancel')
  if (result.isConfirmed) {
    loadingDetails.value = true
    try {
      await driverCrud.updateStatus(selectedDriver.value.id, 'approved')
      closeModal()
      await loadDrivers()
      showSuccess('Driver approved successfully')
    } catch (err) {
      showError('Failed to approve driver', err.message)
    } finally {
      loadingDetails.value = false
    }
  }
}

async function rejectDriver() {
  if (!selectedDriver.value) return
  
  const result = await showConfirm('Reject Driver', 'Are you sure you want to reject this driver?', 'Yes, reject', 'Cancel')
  if (result.isConfirmed) {
    loadingDetails.value = true
    try {
      await driverCrud.updateStatus(selectedDriver.value.id, 'rejected')
      closeModal()
      await loadDrivers()
      showSuccess('Driver rejected')
    } catch (err) {
      showError('Failed to reject driver', err.message)
    } finally {
      loadingDetails.value = false
    }
  }
}

async function exportToCSV() {
  exporting.value = true
  try {
    const csv = await exportDriversToCSV()
    const blob = new Blob([csv], { type: 'text/csv' })
    const url = window.URL.createObjectURL(blob)
    const a = document.createElement('a')
    a.href = url
    a.download = `drivers-${new Date().toISOString().split('T')[0]}.csv`
    a.click()
    window.URL.revokeObjectURL(url)
    showSuccess('Export successful', 'Drivers data has been exported to CSV')
  } catch (err) {
    showError('Failed to export', err.message)
  } finally {
    exporting.value = false
  }
}

onMounted(() => {
  loadDrivers()
})
</script>

