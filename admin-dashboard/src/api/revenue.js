import { supabase } from './supabase'

/**
 * Get the application wallet ID from service_fee_config
 */
async function getAppWalletId() {
  try {
    const { data, error } = await supabase
      .from('service_fee_config')
      .select('app_wallet_id')
      .eq('is_active', true)
      .single()

    if (error) throw error
    return data?.app_wallet_id
  } catch (error) {
    console.error('Error fetching app wallet ID:', error)
    throw error
  }
}

/**
 * Get revenue by day from application wallet transactions
 */
export async function getRevenueByDay(startDate, endDate) {
  try {
    const appWalletId = await getAppWalletId()
    if (!appWalletId) {
      throw new Error('Application wallet not found in service_fee_config')
    }

    const { data, error } = await supabase
      .from('transaction')
      .select('created_at, amount, type')
      .eq('wallet_id', appWalletId)
      .in('type', ['service_fee', 'deposit', 'credit']) // Include service fees and any deposits/credits to app wallet
      .gte('created_at', startDate)
      .lte('created_at', endDate)
      .order('created_at', { ascending: true })

    if (error) throw error

    // Group by date and sum amounts
    const grouped = {}
    data?.forEach(transaction => {
      const date = new Date(transaction.created_at).toISOString().split('T')[0]
      if (!grouped[date]) {
        grouped[date] = 0
      }
      grouped[date] += transaction.amount || 0
    })

    return Object.entries(grouped).map(([date, amount]) => ({
      date,
      amount: Number(amount.toFixed(2))
    }))
  } catch (error) {
    console.error('Error fetching revenue by day:', error)
    throw error
  }
}

/**
 * Get revenue summary (today, this week, this month, total)
 */
export async function getRevenueSummary() {
  try {
    const appWalletId = await getAppWalletId()
    if (!appWalletId) {
      throw new Error('Application wallet not found in service_fee_config')
    }

    const now = new Date()
    const today = new Date(now.getFullYear(), now.getMonth(), now.getDate()).toISOString()
    const weekStart = new Date(now.getTime() - 7 * 24 * 60 * 60 * 1000).toISOString()
    const monthStart = new Date(now.getFullYear(), now.getMonth(), 1).toISOString()

    // Today's revenue
    const { data: todayData } = await supabase
      .from('transaction')
      .select('amount')
      .eq('wallet_id', appWalletId)
      .in('type', ['service_fee', 'deposit', 'credit'])
      .gte('created_at', today)

    const todayRevenue = todayData?.reduce((sum, t) => sum + (t.amount || 0), 0) || 0

    // This week's revenue
    const { data: weekData } = await supabase
      .from('transaction')
      .select('amount')
      .eq('wallet_id', appWalletId)
      .in('type', ['service_fee', 'deposit', 'credit'])
      .gte('created_at', weekStart)

    const weekRevenue = weekData?.reduce((sum, t) => sum + (t.amount || 0), 0) || 0

    // This month's revenue
    const { data: monthData } = await supabase
      .from('transaction')
      .select('amount')
      .eq('wallet_id', appWalletId)
      .in('type', ['service_fee', 'deposit', 'credit'])
      .gte('created_at', monthStart)

    const monthRevenue = monthData?.reduce((sum, t) => sum + (t.amount || 0), 0) || 0

    // Total revenue
    const { data: totalData } = await supabase
      .from('transaction')
      .select('amount')
      .eq('wallet_id', appWalletId)
      .in('type', ['service_fee', 'deposit', 'credit'])

    const totalRevenue = totalData?.reduce((sum, t) => sum + (t.amount || 0), 0) || 0

    return {
      today: Number(todayRevenue.toFixed(2)),
      week: Number(weekRevenue.toFixed(2)),
      month: Number(monthRevenue.toFixed(2)),
      total: Number(totalRevenue.toFixed(2))
    }
  } catch (error) {
    console.error('Error fetching revenue summary:', error)
    throw error
  }
}

/**
 * Get wallet top-up growth (deposits to app wallet)
 */
export async function getWalletTopupGrowth(startDate, endDate) {
  try {
    const appWalletId = await getAppWalletId()
    if (!appWalletId) {
      throw new Error('Application wallet not found in service_fee_config')
    }

    const { data, error } = await supabase
      .from('transaction')
      .select('created_at, amount')
      .eq('wallet_id', appWalletId)
      .eq('type', 'deposit')
      .gte('created_at', startDate)
      .lte('created_at', endDate)
      .order('created_at', { ascending: true })

    if (error) throw error

    // Group by date and sum amounts
    const grouped = {}
    data?.forEach(transaction => {
      const date = new Date(transaction.created_at).toISOString().split('T')[0]
      if (!grouped[date]) {
        grouped[date] = 0
      }
      grouped[date] += transaction.amount || 0
    })

    return Object.entries(grouped).map(([date, amount]) => ({
      date,
      amount: Number(amount.toFixed(2))
    }))
  } catch (error) {
    console.error('Error fetching wallet top-up growth:', error)
    throw error
  }
}

