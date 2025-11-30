<template>
  <AdminLayout>
    <div class="d-flex justify-content-between align-items-center mb-4">
      <h2>Trips Management</h2>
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
            <label class="form-label">Status</label>
            <select v-model="filters.status" class="form-select" @change="applyFilters">
              <option value="">All Status</option>
              <option value="completed">Completed</option>
              <option value="cancelled">Cancelled</option>
              <option value="upcoming">Upcoming</option>
              <option value="in_progress">In Progress</option>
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

    <DataTable
      title="All Trips"
      :columns="columns"
      :data="trips"
      :loading="loading"
      :error="error"
      :pagination="true"
      :current-page="currentPage"
      :page-size="pageSize"
      :total="total"
      :actions="actions"
      @page-change="handlePageChange"
      @action="handleAction"
    >
      <template #cell-driver="{ row }">
        <span v-if="row.driver?.user">
          {{ row.driver.user.first_name }} {{ row.driver.user.last_name }}
        </span>
      </template>
      <template #cell-trip_status="{ value }">
        <span :class="`badge bg-${getStatusBadgeClass(value)}`">
          {{ value }}
        </span>
      </template>
      <template #cell-amount="{ value }">
        {{ formatCurrency(value) }}
      </template>
    </DataTable>

    <!-- Trip Detail Modal -->
    <div
      v-if="selectedTrip"
      class="modal fade show"
      :class="{ 'd-block': showModal }"
      tabindex="-1"
      @click.self="closeModal"
    >
      <div class="modal-dialog modal-xl">
        <div class="modal-content">
          <div class="modal-header">
            <h5 class="modal-title">Trip Details</h5>
            <button type="button" class="btn-close" @click="closeModal"></button>
          </div>
          <div class="modal-body">
            <div v-if="loadingDetails" class="text-center py-3">
              <div class="spinner-border" role="status"></div>
            </div>
            <div v-else>
              <div class="row mb-3">
                <div class="col-md-6">
                  <strong>Origin:</strong> {{ selectedTrip.origin }}
                </div>
                <div class="col-md-6">
                  <strong>Destination:</strong> {{ selectedTrip.destination }}
                </div>
              </div>
              <div class="row mb-3">
                <div class="col-md-6">
                  <strong>Status:</strong>
                  <span :class="`badge bg-${getStatusBadgeClass(selectedTrip.trip_status)} ms-2`">
                    {{ selectedTrip.trip_status }}
                  </span>
                </div>
                <div class="col-md-6">
                  <strong>Amount:</strong> {{ formatCurrency(selectedTrip.amount) }}
                </div>
              </div>
              <div class="row mb-3">
                <div class="col-md-6">
                  <strong>Driver:</strong>
                  <span v-if="selectedTrip.driver?.user">
                    {{ selectedTrip.driver.user.first_name }} {{ selectedTrip.driver.user.last_name }}
                  </span>
                </div>
                <div class="col-md-6">
                  <strong>Duration:</strong>
                  {{ selectedTrip.duration_minutes ? selectedTrip.duration_minutes + ' minutes' : 'N/A' }}
                </div>
              </div>
              <div v-if="selectedTrip.origin_lat && selectedTrip.origin_lng" class="mb-3">
                <strong>Route Map:</strong>
                <div id="trip-map" style="height: 300px; width: 100%; margin-top: 10px;"></div>
              </div>
              <div class="d-flex gap-2 mt-3">
                <button class="btn btn-sm btn-primary" @click="openEditModal">
                  <i class="fas fa-edit me-1"></i>Edit
                </button>
                <button class="btn btn-sm btn-danger" @click="confirmDeleteTrip">
                  <i class="fas fa-trash me-1"></i>Delete
                </button>
              </div>
            </div>
          </div>
        </div>
      </div>
    </div>

    <!-- Edit Trip Modal -->
    <div
      v-if="showEditModal"
      class="modal fade show d-block"
      tabindex="-1"
      @click.self="closeEditModal"
    >
      <div class="modal-dialog modal-lg">
        <div class="modal-content">
          <div class="modal-header">
            <h5 class="modal-title">Edit Trip</h5>
            <button type="button" class="btn-close" @click="closeEditModal"></button>
          </div>
          <div class="modal-body">
            <form @submit.prevent="saveTrip">
              <div class="row g-3">
                <div class="col-md-6">
                  <label class="form-label">Trip Status</label>
                  <select v-model="editForm.tripStatus" class="form-select" required>
                    <option value="upcoming">Upcoming</option>
                    <option value="in_progress">In Progress</option>
                    <option value="completed">Completed</option>
                    <option value="cancelled">Cancelled</option>
                  </select>
                </div>
                <div class="col-md-6">
                  <label class="form-label">Payment Status</label>
                  <select v-model="editForm.paymentStatus" class="form-select" required>
                    <option value="pending">Pending</option>
                    <option value="success">Success</option>
                    <option value="failed">Failed</option>
                  </select>
                </div>
                <div class="col-md-6">
                  <label class="form-label">Amount</label>
                  <input v-model.number="editForm.amount" type="number" step="0.01" class="form-control" required />
                </div>
                <div class="col-md-6">
                  <label class="form-label">Departure Date</label>
                  <input v-model="editForm.departure" type="date" class="form-control" required />
                </div>
                <div class="col-md-6">
                  <label class="form-label">Start Time</label>
                  <input v-model="editForm.startTime" type="time" class="form-control" required />
                </div>
                <div class="col-md-6">
                  <label class="form-label">Origin</label>
                  <input v-model="editForm.origin" type="text" class="form-control" required />
                </div>
                <div class="col-md-6">
                  <label class="form-label">Destination</label>
                  <input v-model="editForm.destination" type="text" class="form-control" required />
                </div>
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
import { ref, onMounted, nextTick } from 'vue'
import AdminLayout from '../../layouts/AdminLayout.vue'
import DataTable from '../../components/DataTable.vue'
import { fetchTrips, fetchTripById, exportTripsToCSV } from '../../api/trips'
import { tripCrud } from '../../api/crud'
import { formatCurrency, formatDate } from '../../utils/formatters'
import { showSuccess, showError, showDeleteConfirm } from '../../utils/swal'

const trips = ref([])
const loading = ref(false)
const error = ref(null)
const currentPage = ref(1)
const pageSize = ref(10)
const total = ref(0)
const selectedTrip = ref(null)
const showModal = ref(false)
const showEditModal = ref(false)
const loadingDetails = ref(false)
const mapInstance = ref(null)
const exporting = ref(false)
const editForm = ref({
  tripStatus: '',
  paymentStatus: '',
  amount: 0,
  origin: '',
  destination: '',
  originLat: 0,
  originLng: 0,
  destinationLat: 0,
  destinationLng: 0,
  departure: '',
  startTime: ''
})

const filters = ref({
  status: '',
  startDate: '',
  endDate: ''
})

const columns = [
  { key: 'id', label: 'ID' },
  { key: 'origin', label: 'Origin' },
  { key: 'destination', label: 'Destination' },
  { key: 'driver', label: 'Driver' },
  { key: 'trip_status', label: 'Status' },
  { key: 'amount', label: 'Amount' },
  { key: 'created_at', label: 'Created', format: 'date' }
]

const actions = [
  { key: 'view', label: 'View', icon: 'fas fa-eye', class: 'btn-outline-primary' },
  { key: 'edit', label: 'Edit', icon: 'fas fa-edit', class: 'btn-outline-warning' },
  { key: 'delete', label: 'Delete', icon: 'fas fa-trash', class: 'btn-outline-danger' }
]

async function loadTrips() {
  loading.value = true
  error.value = null
  
  try {
    const result = await fetchTrips({
      page: currentPage.value,
      pageSize: pageSize.value,
      status: filters.value.status || null,
      startDate: filters.value.startDate || null,
      endDate: filters.value.endDate || null
    })
    trips.value = result.data
    total.value = result.total
  } catch (err) {
    error.value = err.message || 'Failed to load trips'
  } finally {
    loading.value = false
  }
}

function applyFilters() {
  currentPage.value = 1
  loadTrips()
}

function clearFilters() {
  filters.value = {
    status: '',
    startDate: '',
    endDate: ''
  }
  applyFilters()
}

function handlePageChange(page) {
  currentPage.value = page
  loadTrips()
}

async function handleAction(action, row) {
  if (action === 'view') {
    loadingDetails.value = true
    showModal.value = true
    
    try {
      const trip = await fetchTripById(row.id)
      selectedTrip.value = trip
      
      // Initialize map if coordinates are available
      await nextTick()
      if (trip.origin_lat && trip.origin_lng) {
        initializeMap(trip)
      }
    } catch (err) {
      showError('Failed to load trip details', err.message)
    } finally {
      loadingDetails.value = false
    }
  } else if (action === 'edit') {
    selectedTrip.value = row
    editForm.value = {
      tripStatus: row.trip_status || 'upcoming',
      paymentStatus: row.payment_status || 'pending',
      amount: row.amount || 0,
      origin: row.origin || '',
      destination: row.destination || '',
      originLat: row.origin_lat || 0,
      originLng: row.origin_lng || 0,
      destinationLat: row.destination_lat || 0,
      destinationLng: row.destination_lng || 0,
      departure: row.departure ? row.departure.split('T')[0] : '',
      startTime: row.start_time || ''
    }
    showEditModal.value = true
  } else if (action === 'delete') {
    const result = await showDeleteConfirm('this trip')
    if (result.isConfirmed) {
      try {
        await tripCrud.delete(row.id)
        await loadTrips()
        showSuccess('Trip deleted successfully')
      } catch (err) {
        showError('Failed to delete trip', err.message)
      }
    }
  }
}

function initializeMap(trip) {
  // Simple map initialization using Leaflet (you'll need to add Leaflet to package.json)
  // For now, we'll use a placeholder
  const mapContainer = document.getElementById('trip-map')
  if (mapContainer && !mapInstance.value) {
    // Map initialization code would go here
    // You can use Leaflet or Mapbox
    mapContainer.innerHTML = `
      <div style="display: flex; align-items: center; justify-content: center; height: 100%; background: #f0f0f0; border-radius: 4px;">
        <div class="text-center">
          <i class="fas fa-map-marked-alt fa-3x text-muted mb-2"></i>
          <p class="text-muted">Map View<br/>Origin: ${trip.origin}<br/>Destination: ${trip.destination}</p>
        </div>
      </div>
    `
  }
}

function closeModal() {
  showModal.value = false
  selectedTrip.value = null
  mapInstance.value = null
}

function closeEditModal() {
  showEditModal.value = false
  selectedTrip.value = null
}

async function saveTrip() {
  if (!selectedTrip.value) return
  
  loadingDetails.value = true
  try {
    await tripCrud.update(selectedTrip.value.id, {
      ...editForm.value,
      departure: new Date(editForm.value.departure).toISOString()
    })
    await loadTrips()
    closeEditModal()
    showSuccess('Trip updated successfully')
  } catch (err) {
    showError('Failed to update trip', err.message)
  } finally {
    loadingDetails.value = false
  }
}

function openEditModal() {
  if (selectedTrip.value) {
    editForm.value = {
      tripStatus: selectedTrip.value.trip_status || 'upcoming',
      paymentStatus: selectedTrip.value.payment_status || 'pending',
      amount: selectedTrip.value.amount || 0,
      origin: selectedTrip.value.origin || '',
      destination: selectedTrip.value.destination || '',
      originLat: selectedTrip.value.origin_lat || 0,
      originLng: selectedTrip.value.origin_lng || 0,
      destinationLat: selectedTrip.value.destination_lat || 0,
      destinationLng: selectedTrip.value.destination_lng || 0,
      departure: selectedTrip.value.departure ? selectedTrip.value.departure.split('T')[0] : '',
      startTime: selectedTrip.value.start_time || ''
    }
    showModal.value = false
    showEditModal.value = true
  }
}

async function confirmDeleteTrip() {
  if (!selectedTrip.value) return
  
  const result = await showDeleteConfirm('this trip')
  if (result.isConfirmed) {
    loadingDetails.value = true
    try {
      await tripCrud.delete(selectedTrip.value.id)
      closeModal()
      await loadTrips()
      showSuccess('Trip deleted successfully')
    } catch (err) {
      showError('Failed to delete trip', err.message)
    } finally {
      loadingDetails.value = false
    }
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

async function exportToCSV() {
  exporting.value = true
  try {
    const csv = await exportTripsToCSV(filters.value)
    const blob = new Blob([csv], { type: 'text/csv' })
    const url = window.URL.createObjectURL(blob)
    const a = document.createElement('a')
    a.href = url
    a.download = `trips-${new Date().toISOString().split('T')[0]}.csv`
    a.click()
    window.URL.revokeObjectURL(url)
    showSuccess('Export successful', 'Trips data has been exported to CSV')
  } catch (err) {
    showError('Failed to export', err.message)
  } finally {
    exporting.value = false
  }
}

onMounted(() => {
  loadTrips()
})
</script>

