import { supabase } from './supabase'

/**
 * Fetch all passengers with user information
 */
export async function fetchPassengers(page = 1, pageSize = 10, searchTerm = '') {
  try {
    let query = supabase
      .from('passenger')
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
      query = query.or(`user.first_name.ilike.%${searchTerm}%,user.last_name.ilike.%${searchTerm}%,user.email.ilike.%${searchTerm}%`)
    }

    // Apply pagination
    const from = (page - 1) * pageSize
    const to = from + pageSize - 1
    query = query.range(from, to)

    const { data, error } = await query

    if (error) throw error

    // Get total count for pagination
    const { count: totalCount } = await supabase
      .from('passenger')
      .select('*', { count: 'exact', head: true })

    return {
      data: data || [],
      total: totalCount || 0,
      page,
      pageSize
    }
  } catch (error) {
    console.error('Error fetching passengers:', error)
    throw error
  }
}

/**
 * Fetch a single passenger by ID with full details
 */
export async function fetchPassengerById(passengerId) {
  try {
    const { data, error } = await supabase
      .from('passenger')
      .select(`
        *,
        user:user_id (*)
      `)
      .eq('id', passengerId)
      .single()

    if (error) throw error
    return data
  } catch (error) {
    console.error('Error fetching passenger:', error)
    throw error
  }
}

/**
 * Get passenger trip history
 */
export async function getPassengerTripHistory(passengerId, limit = 10) {
  try {
    const { data, error } = await supabase
      .from('trip_passenger')
      .select(`
        *,
        trip:trips (*)
      `)
      .eq('passenger_id', passengerId)
      .order('created_at', { ascending: false })
      .limit(limit)

    if (error) throw error
    return data || []
  } catch (error) {
    console.error('Error fetching passenger trip history:', error)
    throw error
  }
}

/**
 * Get passenger wallet balance
 */
export async function getPassengerWallet(passengerId) {
  try {
    const { data, error } = await supabase
      .from('wallet')
      .select('*')
      .eq('passenger_id', passengerId)
      .single()

    if (error && error.code !== 'PGRST116') throw error // PGRST116 = no rows returned
    return data || null
  } catch (error) {
    console.error('Error fetching passenger wallet:', error)
    throw error
  }
}

/**
 * Get passenger payment history
 */
export async function getPassengerPayments(passengerId, limit = 10) {
  try {
    const { data, error } = await supabase
      .from('payment')
      .select('*')
      .eq('passenger_id', passengerId)
      .order('created_at', { ascending: false })
      .limit(limit)

    if (error) throw error
    return data || []
  } catch (error) {
    console.error('Error fetching passenger payments:', error)
    throw error
  }
}

/**
 * Get total passengers count
 */
export async function getTotalPassengers() {
  try {
    const { count, error } = await supabase
      .from('passenger')
      .select('*', { count: 'exact', head: true })

    if (error) throw error
    return count || 0
  } catch (error) {
    console.error('Error getting total passengers:', error)
    throw error
  }
}

/**
 * Export all passengers to CSV
 */
export async function exportPassengersToCSV() {
  try {
    // Fetch all passengers with user details
    const { data, error } = await supabase
      .from('passenger')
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
      'Passenger ID',
      'User ID',
      'First Name',
      'Last Name',
      'Email',
      'Phone Number',
      'Rating',
      'Created At'
    ]

    const rows = data.map(passenger => [
      passenger.id,
      passenger.user?.id || '',
      passenger.user?.first_name || '',
      passenger.user?.last_name || '',
      passenger.user?.email || '',
      passenger.user?.phone_number || '',
      passenger.rating || '0',
      passenger.created_at || ''
    ])

    const csvContent = [
      headers.join(','),
      ...rows.map(row => row.map(cell => `"${String(cell).replace(/"/g, '""')}"`).join(','))
    ].join('\n')

    return csvContent
  } catch (error) {
    console.error('Error exporting passengers:', error)
    throw error
  }
}

