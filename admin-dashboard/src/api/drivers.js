import { supabase } from './supabase'

/**
 * Fetch all drivers with user information
 */
export async function fetchDrivers(page = 1, pageSize = 10, searchTerm = '') {
  try {
    let query = supabase
      .from('driver')
      .select(`
        *,
        user:user_id (
          id,
          first_name,
          last_name,
          email,
          phone_number,
          is_admin,
          created_at
        )
      `)
      .order('created_at', { ascending: false })

    // Apply search filter if provided
    if (searchTerm) {
      query = query.or(`license_number.ilike.%${searchTerm}%,user.first_name.ilike.%${searchTerm}%,user.last_name.ilike.%${searchTerm}%,user.email.ilike.%${searchTerm}%`)
    }

    // Apply pagination
    const from = (page - 1) * pageSize
    const to = from + pageSize - 1
    query = query.range(from, to)

    const { data, error, count } = await query

    if (error) throw error

    // Get total count for pagination
    const { count: totalCount } = await supabase
      .from('driver')
      .select('*', { count: 'exact', head: true })

    return {
      data: data || [],
      total: totalCount || 0,
      page,
      pageSize
    }
  } catch (error) {
    console.error('Error fetching drivers:', error)
    throw error
  }
}

/**
 * Fetch a single driver by ID with full details
 */
export async function fetchDriverById(driverId) {
  try {
    const { data, error } = await supabase
      .from('driver')
      .select(`
        *,
        user:user_id (*),
        vehicles:driver_vehicle (*)
      `)
      .eq('id', driverId)
      .single()

    if (error) throw error
    return data
  } catch (error) {
    console.error('Error fetching driver:', error)
    throw error
  }
}

/**
 * Get driver statistics (completed trips, average rating, earnings)
 */
export async function getDriverStats(driverId) {
  try {
    // Get completed trips count
    const { count: tripsCount } = await supabase
      .from('trip')
      .select('*', { count: 'exact', head: true })
      .eq('driver_id', driverId)
      .eq('trip_status', 'completed')

    // Get average rating
    const { data: ratings } = await supabase
      .from('driver_rating')
      .select('rating_value')
      .eq('driver_id', driverId)

    const avgRating = ratings && ratings.length > 0
      ? ratings.reduce((sum, r) => sum + r.rating_value, 0) / ratings.length
      : 0

    // Get total earnings from completed trips
    const { data: trips } = await supabase
      .from('trip')
      .select('amount')
      .eq('driver_id', driverId)
      .eq('trip_status', 'completed')

    const totalEarnings = trips
      ? trips.reduce((sum, t) => sum + (t.amount || 0), 0)
      : 0

    return {
      completedTrips: tripsCount || 0,
      averageRating: Math.round(avgRating * 10) / 10,
      totalEarnings
    }
  } catch (error) {
    console.error('Error fetching driver stats:', error)
    throw error
  }
}

/**
 * Update driver status (approve/reject)
 */
export async function updateDriverStatus(driverId, status) {
  try {
    const { data, error } = await supabase
      .from('driver')
      .update({ status })
      .eq('id', driverId)
      .select()
      .single()

    if (error) throw error
    return data
  } catch (error) {
    console.error('Error updating driver status:', error)
    throw error
  }
}

/**
 * Get total drivers count
 */
export async function getTotalDrivers() {
  try {
    const { count, error } = await supabase
      .from('driver')
      .select('*', { count: 'exact', head: true })

    if (error) throw error
    return count || 0
  } catch (error) {
    console.error('Error getting total drivers:', error)
    throw error
  }
}

/**
 * Export all drivers to CSV
 */
export async function exportDriversToCSV() {
  try {
    // Fetch all drivers with user details
    const { data, error } = await supabase
      .from('driver')
      .select(`
        *,
        user:user_id (
          id,
          first_name,
          last_name,
          email,
          phone_number
        )
      `)
      .order('created_at', { ascending: false })

    if (error) throw error

    if (!data || data.length === 0) {
      return 'No data to export'
    }

    const headers = [
      'Driver ID',
      'License Number',
      'Status',
      'User ID',
      'First Name',
      'Last Name',
      'Email',
      'Phone Number',
      'Created At'
    ]

    const rows = data.map(driver => [
      driver.id,
      driver.license_number || '',
      driver.status || '',
      driver.user?.id || '',
      driver.user?.first_name || '',
      driver.user?.last_name || '',
      driver.user?.email || '',
      driver.user?.phone_number || '',
      driver.created_at || ''
    ])

    const csvContent = [
      headers.join(','),
      ...rows.map(row => row.map(cell => `"${String(cell).replace(/"/g, '""')}"`).join(','))
    ].join('\n')

    return csvContent
  } catch (error) {
    console.error('Error exporting drivers:', error)
    throw error
  }
}

