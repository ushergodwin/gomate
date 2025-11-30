import { supabase } from './supabase'

/**
 * Fetch all driver ratings
 */
export async function fetchDriverRatings(page = 1, pageSize = 10) {
  try {
    const from = (page - 1) * pageSize
    const to = from + pageSize - 1

    const { data, error } = await supabase
      .from('driver_rating')
      .select(`
        *,
        driver:driver_id (
          id,
          license_number,
          user:user_id (
            first_name,
            last_name
          )
        ),
        passenger:passenger_id (
          id,
          user:user_id (
            first_name,
            last_name
          )
        )
      `)
      .order('created_at', { ascending: false })
      .range(from, to)

    if (error) throw error

    const { count: totalCount } = await supabase
      .from('driver_rating')
      .select('*', { count: 'exact', head: true })

    return {
      data: data || [],
      total: totalCount || 0,
      page,
      pageSize
    }
  } catch (error) {
    console.error('Error fetching driver ratings:', error)
    throw error
  }
}

/**
 * Fetch all passenger ratings
 */
export async function fetchPassengerRatings(page = 1, pageSize = 10) {
  try {
    const from = (page - 1) * pageSize
    const to = from + pageSize - 1

    const { data, error } = await supabase
      .from('passenger_rating')
      .select(`
        *,
        passenger:passenger_id (
          id,
          user:user_id (
            first_name,
            last_name
          )
        ),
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
      .range(from, to)

    if (error) throw error

    const { count: totalCount } = await supabase
      .from('passenger_rating')
      .select('*', { count: 'exact', head: true })

    return {
      data: data || [],
      total: totalCount || 0,
      page,
      pageSize
    }
  } catch (error) {
    console.error('Error fetching passenger ratings:', error)
    throw error
  }
}

/**
 * Get average driver rating
 */
export async function getAverageDriverRating(driverId = null) {
  try {
    let query = supabase
      .from('driver_rating')
      .select('rating_value')

    if (driverId) {
      query = query.eq('driver_id', driverId)
    }

    const { data, error } = await query

    if (error) throw error

    if (!data || data.length === 0) {
      return 0
    }

    const sum = data.reduce((acc, r) => acc + r.rating_value, 0)
    return Number((sum / data.length).toFixed(2))
  } catch (error) {
    console.error('Error fetching average driver rating:', error)
    throw error
  }
}

/**
 * Get average passenger rating
 */
export async function getAveragePassengerRating(passengerId = null) {
  try {
    let query = supabase
      .from('passenger_rating')
      .select('rating_value')

    if (passengerId) {
      query = query.eq('passenger_id', passengerId)
    }

    const { data, error } = await query

    if (error) throw error

    if (!data || data.length === 0) {
      return 0
    }

    const sum = data.reduce((acc, r) => acc + r.rating_value, 0)
    return Number((sum / data.length).toFixed(2))
  } catch (error) {
    console.error('Error fetching average passenger rating:', error)
    throw error
  }
}

/**
 * Get ratings trend over time
 */
export async function getRatingsTrend(startDate, endDate, type = 'driver') {
  try {
    const tableName = type === 'driver' ? 'driver_ratings' : 'passenger_ratings'
    
    const { data, error } = await supabase
      .from(tableName)
      .select('created_at, rating_value')
      .gte('created_at', startDate)
      .lte('created_at', endDate)
      .order('created_at', { ascending: true })

    if (error) throw error

    // Group by date and calculate average
    const grouped = {}
    data?.forEach(rating => {
      const date = new Date(rating.created_at).toISOString().split('T')[0]
      if (!grouped[date]) {
        grouped[date] = { sum: 0, count: 0 }
      }
      grouped[date].sum += rating.rating_value
      grouped[date].count++
    })

    return Object.entries(grouped).map(([date, stats]) => ({
      date,
      average: Number((stats.sum / stats.count).toFixed(2))
    }))
  } catch (error) {
    console.error('Error fetching ratings trend:', error)
    throw error
  }
}

/**
 * Get top rated drivers
 */
export async function getTopRatedDrivers(limit = 10) {
  try {
    const { data: ratings } = await supabase
      .from('driver_rating')
      .select('driver_id, rating_value')

    if (!ratings || ratings.length === 0) {
      return []
    }

    // Calculate average rating per driver
    const driverRatings = {}
    ratings.forEach(r => {
      if (!driverRatings[r.driver_id]) {
        driverRatings[r.driver_id] = { sum: 0, count: 0 }
      }
      driverRatings[r.driver_id].sum += r.rating_value
      driverRatings[r.driver_id].count++
    })

    // Get driver details
    const driverIds = Object.keys(driverRatings).map(Number)
    const { data: drivers } = await supabase
      .from('driver')
      .select(`
        id,
        license_number,
        user:user_id (
          first_name,
          last_name
        )
      `)
      .in('id', driverIds)

    // Combine and sort
    const topDrivers = drivers?.map(driver => {
      const stats = driverRatings[driver.id]
      return {
        ...driver,
        averageRating: Number((stats.sum / stats.count).toFixed(2)),
        totalRatings: stats.count
      }
    }).sort((a, b) => b.averageRating - a.averageRating).slice(0, limit) || []

    return topDrivers
  } catch (error) {
    console.error('Error fetching top rated drivers:', error)
    throw error
  }
}

