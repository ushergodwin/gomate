import { supabase } from './supabase'

/**
 * Fetch all trips with filters
 */
export async function fetchTrips({
  page = 1,
  pageSize = 10,
  driverId = null,
  passengerId = null,
  status = null,
  startDate = null,
  endDate = null
} = {}) {
  try {
    let query = supabase
      .from('trip')
      .select(`
        *,
        driver:driver_id (
          id,
          license_number,
          user:user_id (
            id,
            first_name,
            last_name,
            phone_number
          )
        ),
        vehicle:vehicle_id (*)
      `)
      .order('created_at', { ascending: false })

    // Apply filters
    if (driverId) {
      query = query.eq('driver_id', driverId)
    }

    if (status) {
      query = query.eq('trip_status', status)
    }

    if (startDate) {
      query = query.gte('created_at', startDate)
    }

    if (endDate) {
      query = query.lte('created_at', endDate)
    }

    // Apply pagination
    const from = (page - 1) * pageSize
    const to = from + pageSize - 1
    query = query.range(from, to)

    const { data, error } = await query

    if (error) throw error

    // If passenger filter is applied, filter by trip_passengers
    let filteredData = data || []
    if (passengerId) {
      const { data: tripPassengers } = await supabase
        .from('trip_passenger')
        .select('trip_id')
        .eq('passenger_id', passengerId)

      const tripIds = tripPassengers?.map(tp => tp.trip_id) || []
      filteredData = filteredData.filter(t => tripIds.includes(t.id))
    }

    // Get total count
    let countQuery = supabase
      .from('trip')
      .select('*', { count: 'exact', head: true })

    if (driverId) countQuery = countQuery.eq('driver_id', driverId)
    if (status) countQuery = countQuery.eq('trip_status', status)
    if (startDate) countQuery = countQuery.gte('created_at', startDate)
    if (endDate) countQuery = countQuery.lte('created_at', endDate)

    const { count: totalCount } = await countQuery

    return {
      data: filteredData,
      total: totalCount || 0,
      page,
      pageSize
    }
  } catch (error) {
    console.error('Error fetching trips:', error)
    throw error
  }
}

/**
 * Fetch a single trip by ID with full details
 */
export async function fetchTripById(tripId) {
  try {
    const { data, error } = await supabase
      .from('trip')
      .select(`
        *,
        driver:driver_id (
          *,
          user:user_id (*)
        ),
        vehicle:vehicle_id (*),
        passengers:trip_passenger (
          *,
          passenger:passenger_id (
            *,
            user:user_id (*)
          )
        )
      `)
      .eq('id', tripId)
      .single()

    if (error) throw error
    return data
  } catch (error) {
    console.error('Error fetching trip:', error)
    throw error
  }
}

/**
 * Get trips per day for chart
 */
export async function getTripsPerDay(startDate, endDate) {
  try {
    const { data, error } = await supabase
      .from('trip')
      .select('created_at, trip_status')
      .gte('created_at', startDate)
      .lte('created_at', endDate)
      .order('created_at', { ascending: true })

    if (error) throw error

    // Group by date
    const grouped = {}
    data?.forEach(trip => {
      const date = new Date(trip.created_at).toISOString().split('T')[0]
      if (!grouped[date]) {
        grouped[date] = 0
      }
      grouped[date]++
    })

    return Object.entries(grouped).map(([date, count]) => ({
      date,
      count
    }))
  } catch (error) {
    console.error('Error fetching trips per day:', error)
    throw error
  }
}

/**
 * Get trip status distribution
 */
export async function getTripStatusDistribution() {
  try {
    const { data, error } = await supabase
      .from('trip')
      .select('trip_status')

    if (error) throw error

    const distribution = {
      completed: 0,
      cancelled: 0,
      upcoming: 0,
      in_progress: 0
    }

    data?.forEach(trip => {
      const status = trip.trip_status || 'upcoming'
      if (distribution.hasOwnProperty(status)) {
        distribution[status]++
      }
    })

    return distribution
  } catch (error) {
    console.error('Error fetching trip status distribution:', error)
    throw error
  }
}

/**
 * Get active trips count (in_progress)
 */
export async function getActiveTripsCount() {
  try {
    const { count, error } = await supabase
      .from('trip')
      .select('*', { count: 'exact', head: true })
      .eq('trip_status', 'in_progress')

    if (error) throw error
    return count || 0
  } catch (error) {
    console.error('Error getting active trips count:', error)
    throw error
  }
}

/**
 * Get latest trips
 */
export async function getLatestTrips(limit = 10) {
  try {
    const { data, error } = await supabase
      .from('trip')
      .select(`
        *,
        driver:driver_id (
          id,
          license_number,
          user:user_id (
            first_name,
            last_name
          )
        )
      `)
      .order('created_at', { ascending: false })
      .limit(limit)

    if (error) throw error
    return data || []
  } catch (error) {
    console.error('Error fetching latest trips:', error)
    throw error
  }
}

/**
 * Export all trips to CSV
 */
export async function exportTripsToCSV(filters = {}) {
  try {
    let query = supabase
      .from('trip')
      .select(`
        *,
        driver:driver_id (
          id,
          license_number,
          user:user_id (
            id,
            first_name,
            last_name,
            email,
            phone_number
          )
        ),
        vehicle:driver_vehicle!trip_vehicle_id_fkey (
          id,
          vehicle_name,
          vehicle_reg_no
        )
      `)
      .order('created_at', { ascending: false })

    // Apply filters
    if (filters.driverId) {
      query = query.eq('driver_id', filters.driverId)
    }
    if (filters.status) {
      query = query.eq('trip_status', filters.status)
    }
    if (filters.startDate) {
      query = query.gte('created_at', filters.startDate)
    }
    if (filters.endDate) {
      query = query.lte('created_at', filters.endDate)
    }

    const { data, error } = await query

    if (error) throw error

    if (!data || data.length === 0) {
      return 'No data to export'
    }

    const headers = [
      'Trip ID',
      'Origin',
      'Destination',
      'Amount',
      'Trip Status',
      'Payment Status',
      'Driver ID',
      'Driver Name',
      'Driver Email',
      'Driver Phone',
      'Vehicle Name',
      'Vehicle Reg No',
      'Departure',
      'Created At'
    ]

    const rows = data.map(trip => [
      trip.id,
      trip.origin || '',
      trip.destination || '',
      trip.amount || '0',
      trip.trip_status || '',
      trip.payment_status || '',
      trip.driver?.id || '',
      trip.driver?.user ? `${trip.driver.user.first_name} ${trip.driver.user.last_name}` : '',
      trip.driver?.user?.email || '',
      trip.driver?.user?.phone_number || '',
      trip.vehicle?.vehicle_name || '',
      trip.vehicle?.vehicle_reg_no || '',
      trip.departure || '',
      trip.created_at || ''
    ])

    const csvContent = [
      headers.join(','),
      ...rows.map(row => row.map(cell => `"${String(cell).replace(/"/g, '""')}"`).join(','))
    ].join('\n')

    return csvContent
  } catch (error) {
    console.error('Error exporting trips:', error)
    throw error
  }
}

