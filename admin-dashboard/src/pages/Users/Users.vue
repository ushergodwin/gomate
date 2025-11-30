<template>
  <AdminLayout>
    <div class="d-flex justify-content-between align-items-center mb-4">
      <h2>Users Management</h2>
      <button class="btn btn-primary" @click="exportToCSV" :disabled="exporting">
        <span v-if="exporting" class="spinner-border spinner-border-sm me-2" role="status"></span>
        <i v-else class="fas fa-download me-2"></i>{{ exporting ? 'Exporting...' : 'Export CSV' }}
      </button>
    </div>

    <DataTable
      title="All Users"
      :columns="columns"
      :data="users"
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
      <template #cell-is_admin="{ value }">
        <span :class="`badge bg-${value ? 'success' : 'secondary'}`">
          {{ value ? 'Admin' : 'User' }}
        </span>
      </template>
      <template #cell-role="{ row }">
        <span v-if="row.driver" class="badge bg-primary">Driver</span>
        <span v-else-if="row.passenger" class="badge bg-info">Passenger</span>
        <span v-else class="badge bg-secondary">None</span>
      </template>
    </DataTable>

    <!-- User Detail Modal -->
    <div
      v-if="selectedUser"
      class="modal fade show"
      :class="{ 'd-block': showModal }"
      tabindex="-1"
      @click.self="closeModal"
    >
      <div class="modal-dialog modal-lg">
        <div class="modal-content">
          <div class="modal-header">
            <h5 class="modal-title">User Details</h5>
            <button type="button" class="btn-close" @click="closeModal"></button>
          </div>
          <div class="modal-body">
            <div v-if="loadingDetails" class="text-center py-3">
              <div class="spinner-border" role="status"></div>
            </div>
            <div v-else>
              <div class="row mb-3">
                <div class="col-md-6">
                  <strong>Name:</strong> {{ selectedUser.first_name }} {{ selectedUser.last_name }}
                </div>
                <div class="col-md-6">
                  <strong>Email:</strong> {{ selectedUser.email }}
                </div>
              </div>
              <div class="row mb-3">
                <div class="col-md-6">
                  <strong>Phone:</strong> {{ selectedUser.phone_number }}
                </div>
                <div class="col-md-6">
                  <strong>Role:</strong>
                  <span v-if="selectedUser.driver" class="badge bg-primary ms-2">Driver</span>
                  <span v-else-if="selectedUser.passenger" class="badge bg-info ms-2">Passenger</span>
                </div>
              </div>
              <div class="row mb-3">
                <div class="col-md-6">
                  <strong>Admin:</strong>
                  <span :class="`badge bg-${selectedUser.is_admin ? 'success' : 'secondary'} ms-2`">
                    {{ selectedUser.is_admin ? 'Yes' : 'No' }}
                  </span>
                </div>
                <div class="col-md-6">
                  <strong>Created:</strong> {{ formatDate(selectedUser.created_at) }}
                </div>
              </div>
              
              <hr />
              
              <div class="d-flex gap-2">
                <button
                  class="btn btn-sm"
                  :class="selectedUser.is_admin ? 'btn-warning' : 'btn-success'"
                  @click="toggleAdminStatus"
                >
                  {{ selectedUser.is_admin ? 'Remove Admin' : 'Make Admin' }}
                </button>
                <button class="btn btn-sm btn-primary" @click="openEditModal">
                  <i class="fas fa-edit me-1"></i>Edit
                </button>
                <button class="btn btn-sm btn-danger" @click="confirmDelete">
                  <i class="fas fa-trash me-1"></i>Delete
                </button>
              </div>
            </div>
          </div>
        </div>
      </div>
    </div>

    <!-- Edit User Modal -->
    <div
      v-if="showEditModal"
      class="modal fade show d-block"
      tabindex="-1"
      @click.self="closeEditModal"
    >
      <div class="modal-dialog modal-lg">
        <div class="modal-content">
          <div class="modal-header">
            <h5 class="modal-title">Edit User</h5>
            <button type="button" class="btn-close" @click="closeEditModal"></button>
          </div>
          <div class="modal-body">
            <form @submit.prevent="saveUser">
              <div class="row g-3">
                <div class="col-md-6">
                  <label class="form-label">First Name</label>
                  <input v-model="editForm.firstName" type="text" class="form-control" required />
                </div>
                <div class="col-md-6">
                  <label class="form-label">Last Name</label>
                  <input v-model="editForm.lastName" type="text" class="form-control" required />
                </div>
                <div class="col-md-6">
                  <label class="form-label">Email</label>
                  <input v-model="editForm.email" type="email" class="form-control" required />
                </div>
                <div class="col-md-6">
                  <label class="form-label">Phone Number</label>
                  <input v-model="editForm.phoneNumber" type="text" class="form-control" required />
                </div>
                <div class="col-md-6">
                  <label class="form-label">NIN</label>
                  <input v-model="editForm.nin" type="text" class="form-control" />
                </div>
                <div class="col-md-6">
                  <label class="form-label">Date of Birth</label>
                  <input v-model="editForm.dob" type="date" class="form-control" required />
                </div>
                <div class="col-md-6">
                  <div class="form-check">
                    <input v-model="editForm.isAdmin" type="checkbox" class="form-check-input" id="isAdmin" />
                    <label class="form-check-label" for="isAdmin">Is Admin</label>
                  </div>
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
import { ref, onMounted } from 'vue'
import AdminLayout from '../../layouts/AdminLayout.vue'
import DataTable from '../../components/DataTable.vue'
import { fetchUsers, updateUserAdminStatus, exportUsersToCSV } from '../../api/users'
import { userCrud } from '../../api/crud'
import { formatDate } from '../../utils/formatters'
import { showSuccess, showError, showDeleteConfirm } from '../../utils/swal'

const users = ref([])
const loading = ref(false)
const error = ref(null)
const currentPage = ref(1)
const pageSize = ref(10)
const total = ref(0)
const searchTerm = ref('')
const selectedUser = ref(null)
const showModal = ref(false)
const showEditModal = ref(false)
const loadingDetails = ref(false)
const deletingUserId = ref(null)
const exporting = ref(false)
const editForm = ref({
  firstName: '',
  lastName: '',
  email: '',
  phoneNumber: '',
  nin: '',
  dob: '',
  isAdmin: false
})

const columns = [
  { key: 'id', label: 'ID' },
  { key: 'first_name', label: 'First Name' },
  { key: 'last_name', label: 'Last Name' },
  { key: 'email', label: 'Email' },
  { key: 'phone_number', label: 'Phone' },
  { key: 'is_admin', label: 'Admin' },
  { key: 'role', label: 'Role' },
  { key: 'created_at', label: 'Created', format: 'date' }
]

const actions = [
  { key: 'view', label: 'View', icon: 'fas fa-eye', class: 'btn-outline-primary' },
  { key: 'edit', label: 'Edit', icon: 'fas fa-edit', class: 'btn-outline-warning' },
  { key: 'delete', label: 'Delete', icon: 'fas fa-trash', class: 'btn-outline-danger' }
]

async function loadUsers() {
  loading.value = true
  error.value = null
  
  try {
    const result = await fetchUsers(currentPage.value, pageSize.value, searchTerm.value)
    users.value = result.data
    total.value = result.total
  } catch (err) {
    error.value = err.message || 'Failed to load users'
  } finally {
    loading.value = false
  }
}

function handleSearch(term) {
  searchTerm.value = term
  currentPage.value = 1
  loadUsers()
}

function handlePageChange(page) {
  currentPage.value = page
  loadUsers()
}

async function handleAction(action, row) {
  if (action === 'view') {
    selectedUser.value = row
    showModal.value = true
  } else if (action === 'edit') {
    selectedUser.value = row
    editForm.value = {
      firstName: row.first_name || '',
      lastName: row.last_name || '',
      email: row.email || '',
      phoneNumber: row.phone_number || '',
      nin: row.nin || '',
      dob: row.dob ? row.dob.split('T')[0] : '',
      isAdmin: row.is_admin || false
    }
    showEditModal.value = true
  } else if (action === 'delete') {
    const result = await showDeleteConfirm(`${row.first_name} ${row.last_name}`)
    if (result.isConfirmed) {
      deletingUserId.value = row.id
      try {
        await userCrud.delete(row.id)
        await loadUsers()
        showSuccess('User deleted successfully')
      } catch (err) {
        showError('Failed to delete user', err.message)
      } finally {
        deletingUserId.value = null
      }
    }
  }
}

function closeModal() {
  showModal.value = false
  selectedUser.value = null
}

function openEditModal() {
  if (selectedUser.value) {
    editForm.value = {
      firstName: selectedUser.value.first_name || '',
      lastName: selectedUser.value.last_name || '',
      email: selectedUser.value.email || '',
      phoneNumber: selectedUser.value.phone_number || '',
      nin: selectedUser.value.nin || '',
      dob: selectedUser.value.dob ? selectedUser.value.dob.split('T')[0] : '',
      isAdmin: selectedUser.value.is_admin || false
    }
    showModal.value = false
    showEditModal.value = true
  }
}

function closeEditModal() {
  showEditModal.value = false
  selectedUser.value = null
}

async function saveUser() {
  if (!selectedUser.value) return
  
  loadingDetails.value = true
  try {
    await userCrud.update(selectedUser.value.id, {
      ...editForm.value,
      dob: new Date(editForm.value.dob).toISOString()
    })
    await loadUsers()
    closeEditModal()
    showSuccess('User updated successfully')
  } catch (err) {
    showError('Failed to update user', err.message)
  } finally {
    loadingDetails.value = false
  }
}

async function confirmDelete() {
  if (!selectedUser.value) return
  
  const result = await showDeleteConfirm(`${selectedUser.value.first_name} ${selectedUser.value.last_name}`)
  if (result.isConfirmed) {
    loadingDetails.value = true
    try {
      await userCrud.delete(selectedUser.value.id)
      closeModal()
      await loadUsers()
      showSuccess('User deleted successfully')
    } catch (err) {
      showError('Failed to delete user', err.message)
    } finally {
      loadingDetails.value = false
    }
  }
}

async function toggleAdminStatus() {
  if (!selectedUser.value) return
  
  loadingDetails.value = true
  try {
    await updateUserAdminStatus(selectedUser.value.id, !selectedUser.value.is_admin)
    selectedUser.value.is_admin = !selectedUser.value.is_admin
    // Update in list
    const index = users.value.findIndex(u => u.id === selectedUser.value.id)
    if (index !== -1) {
      users.value[index].is_admin = selectedUser.value.is_admin
    }
  } catch (err) {
    showError('Failed to update admin status', err.message)
  } finally {
    loadingDetails.value = false
  }
}

async function exportToCSV() {
  exporting.value = true
  try {
    const csv = await exportUsersToCSV()
    const blob = new Blob([csv], { type: 'text/csv' })
    const url = window.URL.createObjectURL(blob)
    const a = document.createElement('a')
    a.href = url
    a.download = `users-${new Date().toISOString().split('T')[0]}.csv`
    a.click()
    window.URL.revokeObjectURL(url)
    showSuccess('Export successful', 'Users data has been exported to CSV')
  } catch (err) {
    showError('Failed to export', err.message)
  } finally {
    exporting.value = false
  }
}

onMounted(() => {
  loadUsers()
})
</script>

