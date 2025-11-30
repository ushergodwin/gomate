<template>
  <div class="admin-layout">
    <!-- Sidebar -->
    <aside :class="['sidebar', { 'collapsed': sidebarCollapsed }]">
      <div class="sidebar-header">
        <div class="d-flex align-items-center">
          <img :src="logoWhiteImg" alt="Gomate" style="height: 32px; width: auto; margin-right: 8px;" v-if="!sidebarCollapsed" />
          <img :src="logoWhiteImg" alt="Gomate" style="height: 32px; width: auto;" v-else />
          <h4 class="mb-0 text-white" v-if="!sidebarCollapsed">
            Gomate
          </h4>
        </div>
        <button class="btn btn-link text-white p-0" @click="toggleSidebar">
          <i class="fas fa-bars"></i>
        </button>
      </div>
      
      <nav class="sidebar-nav">
        <router-link
          v-for="item in menuItems"
          :key="item.path"
          :to="item.path"
          class="nav-item"
          :class="{ active: $route.path === item.path }"
        >
          <i :class="item.icon"></i>
          <span v-if="!sidebarCollapsed">{{ item.label }}</span>
        </router-link>
      </nav>
    </aside>

    <!-- Main Content -->
    <div class="main-content" :class="{ 'sidebar-expanded': !sidebarCollapsed }">
      <!-- Top Bar -->
      <header class="topbar">
        <div class="d-flex justify-content-between align-items-center w-100">
          <div>
            <button class="btn btn-link d-md-none" @click="toggleSidebar">
              <i class="fas fa-bars"></i>
            </button>
            <h5 class="mb-0 d-none d-md-inline">{{ currentPageTitle }}</h5>
          </div>
          
          <div class="d-flex align-items-center gap-3">
            <div class="dropdown">
              <button
                class="btn btn-link text-dark dropdown-toggle"
                type="button"
                data-bs-toggle="dropdown"
              >
                <i class="fas fa-user-circle fa-lg"></i>
                <span class="ms-2 d-none d-md-inline">{{ user?.first_name }} {{ user?.last_name }}</span>
              </button>
              <ul class="dropdown-menu dropdown-menu-end">
                <li>
                  <router-link class="dropdown-item" to="/settings">
                    <i class="fas fa-cog me-2"></i>Settings
                  </router-link>
                </li>
                <li><hr class="dropdown-divider" /></li>
                <li>
                  <button class="dropdown-item text-danger" @click="handleLogout">
                    <i class="fas fa-sign-out-alt me-2"></i>Logout
                  </button>
                </li>
              </ul>
            </div>
          </div>
        </div>
      </header>

      <!-- Page Content -->
      <main class="content-area">
        <slot></slot>
      </main>
    </div>
  </div>
</template>

<script setup>
import { ref, computed, onMounted } from 'vue'
import { useRouter, useRoute } from 'vue-router'
import { useAuthStore } from '../store/auth'
import logoWhiteImg from '@/assets/images/logo-white.png'

const router = useRouter()
const route = useRoute()
const authStore = useAuthStore()

const sidebarCollapsed = ref(false)
const user = computed(() => authStore.user)

const menuItems = [
  { path: '/dashboard', label: 'Dashboard', icon: 'fas fa-home' },
  { path: '/users', label: 'Users', icon: 'fas fa-users' },
  { path: '/drivers', label: 'Drivers', icon: 'fas fa-id-card' },
  { path: '/passengers', label: 'Passengers', icon: 'fas fa-user-friends' },
  { path: '/trips', label: 'Trips', icon: 'fas fa-route' },
  { path: '/payments', label: 'Payments', icon: 'fas fa-money-bill-wave' },
  { path: '/wallets', label: 'Wallets', icon: 'fas fa-wallet' },
  { path: '/withdrawal-requests', label: 'Withdrawals', icon: 'fas fa-money-check-alt' },
  { path: '/ratings', label: 'Ratings', icon: 'fas fa-star' },
  { path: '/settings', label: 'Settings', icon: 'fas fa-cog' }
]

const currentPageTitle = computed(() => {
  const item = menuItems.find(item => item.path === route.path)
  return item ? item.label : 'Dashboard'
})

function toggleSidebar() {
  sidebarCollapsed.value = !sidebarCollapsed.value
}

async function handleLogout() {
  try {
    await authStore.signOut()
    router.push('/login')
  } catch (error) {
    console.error('Logout error:', error)
  }
}

onMounted(() => {
  // Check authentication
  authStore.checkAuth()
})
</script>

<style scoped>
.admin-layout {
  display: flex;
  min-height: 100vh;
  background-color: #f8f9fa;
}

.sidebar {
  position: fixed;
  left: 0;
  top: 0;
  height: 100vh;
  width: 250px;
  background: linear-gradient(180deg, #E67E22 0%, #F7941D 100%);
  color: white;
  transition: width 0.3s ease;
  z-index: 1000;
  overflow-y: auto;
}

.sidebar.collapsed {
  width: 70px;
}

.sidebar-header {
  padding: 1.5rem;
  display: flex;
  justify-content: space-between;
  align-items: center;
  border-bottom: 1px solid rgba(255, 255, 255, 0.1);
}

.sidebar-nav {
  padding: 1rem 0;
}

.nav-item {
  display: flex;
  align-items: center;
  padding: 0.75rem 1.5rem;
  color: rgba(255, 255, 255, 0.8);
  text-decoration: none;
  transition: all 0.2s;
  border-left: 3px solid transparent;
}

.nav-item:hover {
  background-color: rgba(255, 255, 255, 0.1);
  color: white;
}

.nav-item.active {
  background-color: rgba(255, 255, 255, 0.15);
  color: white;
  border-left-color: white;
}

.nav-item i {
  width: 20px;
  margin-right: 0.75rem;
}

.sidebar.collapsed .nav-item span {
  display: none;
}

.sidebar.collapsed .nav-item i {
  margin-right: 0;
}

.main-content {
  flex: 1;
  margin-left: 250px;
  transition: margin-left 0.3s ease;
  display: flex;
  flex-direction: column;
}

.main-content.sidebar-expanded {
  margin-left: 250px;
}

.sidebar.collapsed ~ .main-content {
  margin-left: 70px;
}

.topbar {
  background: white;
  padding: 1rem 2rem;
  box-shadow: 0 2px 4px rgba(0, 0, 0, 0.1);
  position: sticky;
  top: 0;
  z-index: 100;
}

.content-area {
  flex: 1;
  padding: 2rem;
  overflow-y: auto;
}

@media (max-width: 768px) {
  .sidebar {
    transform: translateX(-100%);
  }
  
  .sidebar:not(.collapsed) {
    transform: translateX(0);
  }
  
  .main-content {
    margin-left: 0 !important;
  }
}
</style>

