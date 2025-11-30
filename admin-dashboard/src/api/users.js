import { supabase } from './supabase'

/**
 * Fetch all users with pagination and search
 */
export async function fetchUsers(page = 1, pageSize = 10, searchTerm = '') {
  try {
    let query = supabase
      .from('user')
      .select(`
        *,
        driver:driver!user_id (*),
        passenger:passenger!user_id (*)
      `)
      .order('created_at', { ascending: false })

    // Apply search filter if provided
    if (searchTerm) {
      query = query.or(`first_name.ilike.%${searchTerm}%,last_name.ilike.%${searchTerm}%,email.ilike.%${searchTerm}%,phone_number.ilike.%${searchTerm}%`)
    }

    // Apply pagination
    const from = (page - 1) * pageSize
    const to = from + pageSize - 1
    query = query.range(from, to)

    const { data, error } = await query

    if (error) throw error

    // Get total count for pagination
    const { count: totalCount } = await supabase
      .from('user')
      .select('*', { count: 'exact', head: true })

    return {
      data: data || [],
      total: totalCount || 0,
      page,
      pageSize
    }
  } catch (error) {
    console.error('Error fetching users:', error)
    throw error
  }
}

/**
 * Fetch a single user by ID with full details
 */
export async function fetchUserById(userId) {
  try {
    const { data, error } = await supabase
      .from('user')
      .select(`
        *,
        driver:driver!user_id (*),
        passenger:passenger!user_id (*)
      `)
      .eq('id', userId)
      .single()

    if (error) throw error
    return data
  } catch (error) {
    console.error('Error fetching user:', error)
    throw error
  }
}

/**
 * Update user is_admin status
 */
export async function updateUserAdminStatus(userId, isAdmin) {
  try {
    const { data, error } = await supabase
      .from('user')
      .update({ is_admin: isAdmin })
      .eq('id', userId)
      .select()
      .single()

    if (error) throw error
    return data
  } catch (error) {
    console.error('Error updating user admin status:', error)
    throw error
  }
}

/**
 * Suspend/Activate user (assuming there's a suspended/is_active field)
 * If not, we can add a custom field or use a different approach
 */
export async function updateUserStatus(userId, isActive) {
  try {
    // Note: This assumes there's an is_active or suspended field
    // Adjust based on your actual schema
    const { data, error } = await supabase
      .from('user')
      .update({ is_active: isActive })
      .eq('id', userId)
      .select()
      .single()

    if (error) throw error
    return data
  } catch (error) {
    console.error('Error updating user status:', error)
    throw error
  }
}

/**
 * Get user trip history
 */
export async function getUserTripHistory(userId, role = 'passenger') {
  try {
    if (role === 'passenger') {
      // Get passenger ID
      const { data: passenger } = await supabase
        .from('passenger')
        .select('id')
        .eq('user_id', userId)
        .single()

      if (!passenger) return []

      const { data, error } = await supabase
        .from('trip_passenger')
        .select(`
          *,
          trip:trip_id (*)
        `)
        .eq('passenger_id', passenger.id)
        .order('created_at', { ascending: false })

      if (error) throw error
      return data || []
    } else {
      // Get driver ID
      const { data: driver } = await supabase
        .from('driver')
        .select('id')
        .eq('user_id', userId)
        .single()

      if (!driver) return []

      const { data, error } = await supabase
        .from('trip')
        .select('*')
        .eq('driver_id', driver.id)
        .order('created_at', { ascending: false })

      if (error) throw error
      return data || []
    }
  } catch (error) {
    console.error('Error fetching user trip history:', error)
    throw error
  }
}

/**
 * Get user ratings
 */
export async function getUserRatings(userId, role = 'passenger') {
  try {
    if (role === 'passenger') {
      // Get passenger ID
      const { data: passenger } = await supabase
        .from('passenger')
        .select('id')
        .eq('user_id', userId)
        .single()

      if (!passenger) return []

      const { data, error } = await supabase
        .from('passenger_rating')
        .select('*')
        .eq('passenger_id', passenger.id)
        .order('created_at', { ascending: false })

      if (error) throw error
      return data || []
    } else {
      // Get driver ID
      const { data: driver } = await supabase
        .from('driver')
        .select('id')
        .eq('user_id', userId)
        .single()

      if (!driver) return []

      const { data, error } = await supabase
        .from('driver_rating')
        .select('*')
        .eq('driver_id', driver.id)
        .order('created_at', { ascending: false })

      if (error) throw error
      return data || []
    }
  } catch (error) {
    console.error('Error fetching user ratings:', error)
    throw error
  }
}

/**
 * Export all users to CSV
 */
export async function exportUsersToCSV() {
  try {
    // Fetch all users (no pagination limit)
    const { data, error } = await supabase
      .from('user')
      .select(`
        *,
        driver:driver!user_id (*),
        passenger:passenger!user_id (*)
      `)
      .order('created_at', { ascending: false })

    if (error) throw error

    if (!data || data.length === 0) {
      return 'No data to export'
    }

    const headers = [
      'ID',
      'First Name',
      'Last Name',
      'Email',
      'Phone Number',
      'NIN',
      'Date of Birth',
      'Is Admin',
      'Role',
      'Created At'
    ]

    const rows = data.map(user => [
      user.id,
      user.first_name || '',
      user.last_name || '',
      user.email || '',
      user.phone_number || '',
      user.nin || '',
      user.dob || '',
      user.is_admin ? 'Yes' : 'No',
      user.driver ? 'Driver' : user.passenger ? 'Passenger' : 'None',
      user.created_at || ''
    ])

    const csvContent = [
      headers.join(','),
      ...rows.map(row => row.map(cell => `"${String(cell).replace(/"/g, '""')}"`).join(','))
    ].join('\n')

    return csvContent
  } catch (error) {
    console.error('Error exporting users:', error)
    throw error
  }
}

