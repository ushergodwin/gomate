import { defineStore } from 'pinia'
import { supabase } from '../api/supabase'

export const useAuthStore = defineStore('auth', {
  state: () => ({
    user: null,
    loading: false,
    error: null
  }),

  getters: {
    isAuthenticated: (state) => !!state.user,
    isAdmin: (state) => state.user?.is_admin || false
  },

  actions: {
    async signIn(email, password) {
      this.loading = true
      this.error = null

      try {
        const { data, error } = await supabase.auth.signInWithPassword({
          email,
          password
        })

        if (error) throw error

        // Fetch user details from user table
        if (data.user) {
          const { data: userData, error: userError } = await supabase
            .from('user')
            .select('*')
            .eq('email', email)
            .single()

          if (userError) throw userError

          this.user = userData
        }

        return data
      } catch (error) {
        this.error = error.message
        throw error
      } finally {
        this.loading = false
      }
    },

    async signOut() {
      this.loading = true
      try {
        const { error } = await supabase.auth.signOut()
        if (error) throw error
        this.user = null
      } catch (error) {
        this.error = error.message
        throw error
      } finally {
        this.loading = false
      }
    },

    async checkAuth() {
      try {
        const { data: { session } } = await supabase.auth.getSession()
        
        if (session?.user) {
          const { data: userData, error } = await supabase
            .from('user')
            .select('*')
            .eq('email', session.user.email)
            .single()

          if (!error && userData) {
            this.user = userData
          }
        }
      } catch (error) {
        console.error('Error checking auth:', error)
      }
    }
  }
})

