import { supabase } from './supabase'
import { getRevenueByDay, getRevenueSummary, getWalletTopupGrowth } from './revenue'

/**
 * Fetch all payments with filters
 */
export async function fetchPayments({
  page = 1,
  pageSize = 10,
  status = null,
  paymentType = null,
  startDate = null,
  endDate = null
} = {}) {
  try {
    let query = supabase
      .from('payment')
      .select('*')
      .order('created_at', { ascending: false })

    // Apply filters
    if (status) {
      query = query.eq('status', status)
    }

    if (paymentType) {
      query = query.eq('payment_type', paymentType)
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

    // Get total count
    let countQuery = supabase
      .from('payment')
      .select('*', { count: 'exact', head: true })

    if (status) countQuery = countQuery.eq('status', status)
    if (paymentType) countQuery = countQuery.eq('payment_type', paymentType)
    if (startDate) countQuery = countQuery.gte('created_at', startDate)
    if (endDate) countQuery = countQuery.lte('created_at', endDate)

    const { count: totalCount } = await countQuery

    return {
      data: data || [],
      total: totalCount || 0,
      page,
      pageSize
    }
  } catch (error) {
    console.error('Error fetching payments:', error)
    throw error
  }
}

// Re-export revenue functions for backward compatibility
export { getRevenueByDay, getRevenueSummary, getWalletTopupGrowth }

/**
 * Get payment success ratio
 */
export async function getPaymentSuccessRatio(startDate = null, endDate = null) {
  try {
    let query = supabase
      .from('payment')
      .select('status')

    if (startDate) {
      query = query.gte('created_at', startDate)
    }

    if (endDate) {
      query = query.lte('created_at', endDate)
    }

    const { data, error } = await query

    if (error) throw error

    const total = data?.length || 0
    // Treat both "success" and "completed" as successful
    const successful = data?.filter(p => p.status === 'success' || p.status === 'completed').length || 0
    const failed = data?.filter(p => p.status === 'failed').length || 0
    const pending = data?.filter(p => p.status === 'pending').length || 0

    return {
      total,
      successful,
      failed,
      pending,
      successRate: total > 0 ? (successful / total) * 100 : 0
    }
  } catch (error) {
    console.error('Error fetching payment success ratio:', error)
    throw error
  }
}



/**
 * Get latest payments
 */
export async function getLatestPayments(limit = 10) {
  try {
    const { data, error } = await supabase
      .from('payment')
      .select('*')
      .order('created_at', { ascending: false })
      .limit(limit)

    if (error) throw error
    return data || []
  } catch (error) {
    console.error('Error fetching latest payments:', error)
    throw error
  }
}

/**
 * Export payments to CSV format
 */
export async function exportPaymentsToCSV(filters = {}) {
  try {
    const { data } = await fetchPayments({ ...filters, pageSize: 10000 })
    
    if (!data || data.length === 0) {
      return 'No data to export'
    }

    // Fetch passenger details for payments
    const paymentIds = data.map(p => p.passenger_id).filter(Boolean)
    const passengerDetails = {}
    
    if (paymentIds.length > 0) {
      const { data: passengers } = await supabase
        .from('passenger')
        .select(`
          id,
          user:user_id (
            id,
            first_name,
            last_name,
            email,
            phone_number
          )
        `)
        .in('id', paymentIds)

      if (passengers) {
        passengers.forEach(passenger => {
          if (passenger.user) {
            passengerDetails[passenger.id] = passenger.user
          }
        })
      }
    }

    // CSV headers with user details
    const headers = [
      'ID',
      'Trip ID',
      'Passenger ID',
      'Passenger Name',
      'Passenger Email',
      'Passenger Phone',
      'Amount',
      'Currency',
      'Status',
      'Payment Type',
      'Phone Number',
      'Created At'
    ]
    
    const rows = data.map(p => {
      const passenger = passengerDetails[p.passenger_id]
      return [
        p.id,
        p.trip_id || '',
        p.passenger_id || '',
        passenger ? `${passenger.first_name} ${passenger.last_name}` : '',
        passenger?.email || '',
        passenger?.phone_number || '',
        p.amount,
        p.currency,
        p.status,
        p.payment_type || '',
        p.phone_number,
        p.created_at
      ]
    })

    const csvContent = [
      headers.join(','),
      ...rows.map(row => row.map(cell => `"${cell}"`).join(','))
    ].join('\n')

    return csvContent
  } catch (error) {
    console.error('Error exporting payments:', error)
    throw error
  }
}

