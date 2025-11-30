import { createRouter, createWebHistory } from 'vue-router'
import { useAuthStore } from '../store/auth'

const routes = [
  {
    path: '/login',
    name: 'Login',
    component: () => import('../pages/Login/Login.vue'),
    meta: { requiresAuth: false }
  },
  {
    path: '/',
    redirect: '/dashboard'
  },
  {
    path: '/dashboard',
    name: 'Dashboard',
    component: () => import('../pages/Dashboard/Dashboard.vue'),
    meta: { requiresAuth: true }
  },
  {
    path: '/users',
    name: 'Users',
    component: () => import('../pages/Users/Users.vue'),
    meta: { requiresAuth: true }
  },
  {
    path: '/drivers',
    name: 'Drivers',
    component: () => import('../pages/Drivers/Drivers.vue'),
    meta: { requiresAuth: true }
  },
  {
    path: '/passengers',
    name: 'Passengers',
    component: () => import('../pages/Passengers/Passengers.vue'),
    meta: { requiresAuth: true }
  },
  {
    path: '/trips',
    name: 'Trips',
    component: () => import('../pages/Trips/Trips.vue'),
    meta: { requiresAuth: true }
  },
  {
    path: '/payments',
    name: 'Payments',
    component: () => import('../pages/Payments/Payments.vue'),
    meta: { requiresAuth: true }
  },
  {
    path: '/ratings',
    name: 'Ratings',
    component: () => import('../pages/Ratings/Ratings.vue'),
    meta: { requiresAuth: true }
  },
  {
    path: '/wallets',
    name: 'Wallets',
    component: () => import('../pages/Wallets/Wallets.vue'),
    meta: { requiresAuth: true }
  },
  {
    path: '/wallets/:walletId/transactions',
    name: 'WalletTransactions',
    component: () => import('../pages/WalletTransactions/WalletTransactions.vue'),
    meta: { requiresAuth: true }
  },
  {
    path: '/withdrawal-requests',
    name: 'WithdrawalRequests',
    component: () => import('../pages/WithdrawalRequests/WithdrawalRequests.vue'),
    meta: { requiresAuth: true }
  },
  {
    path: '/settings',
    name: 'Settings',
    component: () => import('../pages/Settings/Settings.vue'),
    meta: { requiresAuth: true }
  }
]

const router = createRouter({
  history: createWebHistory(),
  routes
})

// Navigation guard
router.beforeEach(async (to, from, next) => {
  const authStore = useAuthStore()
  
  // Check authentication
  await authStore.checkAuth()
  
  if (to.meta.requiresAuth && !authStore.isAuthenticated) {
    next('/login')
  } else if (to.path === '/login' && authStore.isAuthenticated) {
    next('/dashboard')
  } else {
    next()
  }
})

export default router

