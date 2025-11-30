import { defineStore } from 'pinia'
import { getRevenueSummary } from '../api/revenue'
import { getTotalDrivers } from '../api/drivers'
import { getTotalPassengers } from '../api/passengers'
import { getActiveTripsCount } from '../api/trips'

export const useDashboardStore = defineStore('dashboard', {
  state: () => ({
    stats: {
      revenue: {
        today: 0,
        week: 0,
        month: 0,
        total: 0
      },
      totalDrivers: 0,
      totalPassengers: 0,
      activeTrips: 0,
      totalPayments: 0
    },
    loading: false,
    error: null
  }),

  actions: {
    async fetchDashboardStats() {
      this.loading = true
      this.error = null

      try {
        // Fetch all stats in parallel
        const [revenue, drivers, passengers, activeTrips] = await Promise.all([
          getRevenueSummary(),
          getTotalDrivers(),
          getTotalPassengers(),
          getActiveTripsCount()
        ])

        this.stats = {
          revenue,
          totalDrivers: drivers,
          totalPassengers: passengers,
          activeTrips: activeTrips,
          totalPayments: 0 // Will be calculated separately if needed
        }
      } catch (error) {
        this.error = error.message
        console.error('Error fetching dashboard stats:', error)
      } finally {
        this.loading = false
      }
    }
  }
})

