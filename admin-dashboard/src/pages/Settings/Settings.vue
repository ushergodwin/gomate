<template>
  <AdminLayout>
    <div class="d-flex justify-content-between align-items-center mb-4">
      <h2>System Settings</h2>
    </div>

    <div class="row">
      <div class="col-lg-8">
        <!-- Admin Profile -->
        <div class="card shadow-sm mb-4">
          <div class="card-header bg-white">
            <h5 class="mb-0">Admin Profile</h5>
          </div>
          <div class="card-body">
            <div v-if="user" class="row g-3">
              <div class="col-md-6">
                <label class="form-label">First Name</label>
                <input v-model="user.first_name" type="text" class="form-control" disabled />
              </div>
              <div class="col-md-6">
                <label class="form-label">Last Name</label>
                <input v-model="user.last_name" type="text" class="form-control" disabled />
              </div>
              <div class="col-md-6">
                <label class="form-label">Email</label>
                <input v-model="user.email" type="email" class="form-control" disabled />
              </div>
              <div class="col-md-6">
                <label class="form-label">Phone Number</label>
                <input v-model="user.phone_number" type="text" class="form-control" disabled />
              </div>
            </div>
          </div>
        </div>

        <!-- App Configuration -->
        <div class="card shadow-sm">
          <div class="card-header bg-white">
            <h5 class="mb-0">App Configuration</h5>
          </div>
          <div class="card-body">
            <div v-if="loadingConfig" class="text-center py-3">
              <div class="spinner-border" role="status"></div>
            </div>
            <div v-else-if="errorConfig" class="alert alert-danger">
              {{ errorConfig }}
            </div>
            <div v-else>
              <div class="row g-3">
                <div class="col-md-6">
                  <label class="form-label">Service Fee Percentage</label>
                  <div class="input-group">
                    <input
                      v-model.number="config.serviceFee"
                      type="number"
                      step="0.1"
                      min="0"
                      max="100"
                      class="form-control"
                    />
                    <span class="input-group-text">%</span>
                  </div>
                </div>
                <div class="col-md-6">
                  <label class="form-label">App Wallet ID</label>
                  <input
                    v-model.number="config.appWalletId"
                    type="number"
                    class="form-control"
                    :disabled="!!config.id"
                    placeholder="Wallet ID for service fees"
                  />
                  <small class="text-muted">Required for new configurations</small>
                </div>
                <div class="col-12">
                  <label class="form-label">Description</label>
                  <textarea
                    v-model="config.description"
                    class="form-control"
                    rows="2"
                    placeholder="Optional description"
                  ></textarea>
                </div>
              </div>
              <div class="mt-4">
                <button class="btn btn-primary" @click="saveConfig" :disabled="saving">
                  <span v-if="saving" class="spinner-border spinner-border-sm me-2"></span>
                  Save Configuration
                </button>
              </div>
            </div>
          </div>
        </div>
      </div>

      <div class="col-lg-4">
        <!-- System Info -->
        <div class="card shadow-sm">
          <div class="card-header bg-white">
            <h5 class="mb-0">System Information</h5>
          </div>
          <div class="card-body">
            <div class="mb-3">
              <strong>Version:</strong> 1.0.0
            </div>
            <div class="mb-3">
              <strong>Last Updated:</strong> {{ formatDate(new Date().toISOString()) }}
            </div>
            <div class="mb-3">
              <strong>Database:</strong> Supabase
            </div>
            <div>
              <strong>Status:</strong>
              <span class="badge bg-success ms-2">Online</span>
            </div>
          </div>
        </div>
      </div>
    </div>
  </AdminLayout>
</template>

<script setup>
import { ref, onMounted } from 'vue'
import { useRouter } from 'vue-router'
import AdminLayout from '../../layouts/AdminLayout.vue'
import { useAuthStore } from '../../store/auth'
import { serviceFeeCrud } from '../../api/crud'
import { formatDate } from '../../utils/formatters'
import { showSuccess, showError, showInfo } from '../../utils/swal'

const authStore = useAuthStore()
const router = useRouter()

const user = ref(null)
const config = ref({
  id: null,
  serviceFee: 0,
  appWalletId: null,
  description: '',
  driverCommission: 0
})
const loadingConfig = ref(false)
const errorConfig = ref(null)
const saving = ref(false)

async function loadUser() {
  await authStore.checkAuth()
  user.value = authStore.user
  
  if (!user.value || !user.value.is_admin) {
    router.push('/dashboard')
  }
}

async function loadConfig() {
  loadingConfig.value = true
  errorConfig.value = null
  
  try {
    const data = await serviceFeeCrud.get()
    
    if (data) {
      config.value.id = data.id
      config.value.serviceFee = data.percentage || 0
      config.value.appWalletId = data.app_wallet_id
      config.value.description = data.description || ''
    }
    
    // Driver commission might be in a different table or calculated
    // For now, we'll set a default or fetch from another config table
  } catch (err) {
    errorConfig.value = err.message || 'Failed to load configuration'
  } finally {
    loadingConfig.value = false
  }
}

async function saveConfig() {
  saving.value = true
  
  try {
    if (config.value.id) {
      // Update existing config
      await serviceFeeCrud.update(config.value.id, {
        percentage: config.value.serviceFee,
        description: config.value.description
      })
    } else {
      // Create new config (requires app wallet ID)
      if (!config.value.appWalletId) {
        showInfo('App Wallet ID Required', 'Please set the App Wallet ID first before creating a new configuration.')
        return
      }
      await serviceFeeCrud.create({
        percentage: config.value.serviceFee,
        appWalletId: config.value.appWalletId,
        description: config.value.description
      })
    }
    
    await loadConfig()
    showSuccess('Configuration saved successfully!')
  } catch (err) {
    showError('Failed to save configuration', err.message)
  } finally {
    saving.value = false
  }
}

onMounted(() => {
  loadUser()
  loadConfig()
})
</script>

