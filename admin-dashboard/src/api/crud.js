import { supabase } from './supabase'

/**
 * USER CRUD Operations
 */
export const userCrud = {
  async delete(userId) {
    try {
      const { error } = await supabase
        .from('user')
        .delete()
        .eq('id', userId)
      
      if (error) throw error
      return true
    } catch (error) {
      console.error('Error deleting user:', error)
      throw error
    }
  },

  async update(userId, data) {
    try {
      const { data: updated, error } = await supabase
        .from('user')
        .update({
          first_name: data.firstName,
          last_name: data.lastName,
          email: data.email,
          phone_number: data.phoneNumber,
          nin: data.nin,
          dob: data.dob,
          is_admin: data.isAdmin
        })
        .eq('id', userId)
        .select()
        .single()
      
      if (error) throw error
      return updated
    } catch (error) {
      console.error('Error updating user:', error)
      throw error
    }
  }
}

/**
 * TRIP CRUD Operations
 */
export const tripCrud = {
  async delete(tripId) {
    try {
      const { error } = await supabase
        .from('trip')
        .delete()
        .eq('id', tripId)
      
      if (error) throw error
      return true
    } catch (error) {
      console.error('Error deleting trip:', error)
      throw error
    }
  },

  async update(tripId, data) {
    try {
      const { data: updated, error } = await supabase
        .from('trip')
        .update({
          trip_status: data.tripStatus,
          payment_status: data.paymentStatus,
          amount: data.amount,
          origin: data.origin,
          destination: data.destination,
          origin_lat: data.originLat,
          origin_lng: data.originLng,
          destination_lat: data.destinationLat,
          destination_lng: data.destinationLng,
          departure: data.departure,
          start_time: data.startTime
        })
        .eq('id', tripId)
        .select()
        .single()
      
      if (error) throw error
      return updated
    } catch (error) {
      console.error('Error updating trip:', error)
      throw error
    }
  }
}

/**
 * DRIVER CRUD Operations
 */
export const driverCrud = {
  async updateStatus(driverId, status) {
    try {
      const { data: updated, error } = await supabase
        .from('driver')
        .update({ status })
        .eq('id', driverId)
        .select()
        .single()
      
      if (error) throw error
      return updated
    } catch (error) {
      console.error('Error updating driver status:', error)
      throw error
    }
  },

  async update(driverId, data) {
    try {
      const { data: updated, error } = await supabase
        .from('driver')
        .update({
          license_number: data.licenseNumber
        })
        .eq('id', driverId)
        .select()
        .single()
      
      if (error) throw error
      return updated
    } catch (error) {
      console.error('Error updating driver:', error)
      throw error
    }
  }
}

/**
 * RATING CRUD Operations
 */
export const ratingCrud = {
  async deleteDriverRating(ratingId) {
    try {
      const { error } = await supabase
        .from('driver_rating')
        .delete()
        .eq('id', ratingId)
      
      if (error) throw error
      return true
    } catch (error) {
      console.error('Error deleting driver rating:', error)
      throw error
    }
  },

  async deletePassengerRating(ratingId) {
    try {
      const { error } = await supabase
        .from('passenger_rating')
        .delete()
        .eq('id', ratingId)
      
      if (error) throw error
      return true
    } catch (error) {
      console.error('Error deleting passenger rating:', error)
      throw error
    }
  }
}

/**
 * SERVICE FEE CONFIG CRUD Operations
 */
export const serviceFeeCrud = {
  async get() {
    try {
      const { data, error } = await supabase
        .from('service_fee_config')
        .select('*')
        .eq('is_active', true)
        .single()
      
      if (error && error.code !== 'PGRST116') throw error
      return data
    } catch (error) {
      console.error('Error fetching service fee config:', error)
      throw error
    }
  },

  async update(configId, data) {
    try {
      const { data: updated, error } = await supabase
        .from('service_fee_config')
        .update({
          percentage: data.percentage,
          description: data.description,
          updated_at: new Date().toISOString()
        })
        .eq('id', configId)
        .select()
        .single()
      
      if (error) throw error
      return updated
    } catch (error) {
      console.error('Error updating service fee config:', error)
      throw error
    }
  },

  async create(data) {
    try {
      // First, deactivate all existing configs
      await supabase
        .from('service_fee_config')
        .update({ is_active: false })
        .eq('is_active', true)
      
      // Create new config
      const { data: created, error } = await supabase
        .from('service_fee_config')
        .insert({
          percentage: data.percentage,
          app_wallet_id: data.appWalletId,
          description: data.description,
          is_active: true,
          created_at: new Date().toISOString(),
          updated_at: new Date().toISOString()
        })
        .select()
        .single()
      
      if (error) throw error
      return created
    } catch (error) {
      console.error('Error creating service fee config:', error)
      throw error
    }
  }
}

