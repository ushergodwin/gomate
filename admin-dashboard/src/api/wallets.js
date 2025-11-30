import { supabase } from './supabase'

/**
 * Fetch all wallets with user information
 */
export async function fetchWallets(page = 1, pageSize = 10, searchTerm = '') {
  try {
    let query = supabase
      .from('wallet')
      .select(`
        *,
        user:user_id (
          id,
          first_name,
          last_name,
          email,
          phone_number
        ),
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
        passenger:passenger_id (
          id,
          user:user_id (
            id,
            first_name,
            last_name,
            email,
            phone_number
          )
        )
      `)
      .order('created_at', { ascending: false })

    // Apply search filter
    if (searchTerm) {
      // Search by user name, email, or phone
      // This is a bit complex with nested relationships, so we'll filter client-side
      // or use a more specific query
    }

    // Apply pagination
    const from = (page - 1) * pageSize
    const to = from + pageSize - 1
    query = query.range(from, to)

    const { data, error } = await query

    if (error) throw error

    // Get total count
    const { count: totalCount } = await supabase
      .from('wallet')
      .select('*', { count: 'exact', head: true })

    // Filter by search term if provided (client-side filtering)
    let filteredData = data || []
    if (searchTerm) {
      const searchLower = searchTerm.toLowerCase()
      filteredData = filteredData.filter(wallet => {
        const userName = getUserName(wallet)
        return userName.toLowerCase().includes(searchLower) ||
               wallet.id.toString().includes(searchTerm)
      })
    }

    return {
      data: filteredData,
      total: totalCount || 0,
      page,
      pageSize
    }
  } catch (error) {
    console.error('Error fetching wallets:', error)
    throw error
  }
}

/**
 * Get wallet by ID with full details
 */
export async function fetchWalletById(walletId) {
  try {
    const { data, error } = await supabase
      .from('wallet')
      .select(`
        *,
        user:user_id (
          id,
          first_name,
          last_name,
          email,
          phone_number
        ),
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
        passenger:passenger_id (
          id,
          user:user_id (
            id,
            first_name,
            last_name,
            email,
            phone_number
          )
        )
      `)
      .eq('id', walletId)
      .single()

    if (error) throw error
    return data
  } catch (error) {
    console.error('Error fetching wallet:', error)
    throw error
  }
}

/**
 * Get wallet transactions
 */
export async function getWalletTransactions(walletId, limit = 50) {
  try {
    const { data, error } = await supabase
      .from('transaction')
      .select('*')
      .eq('wallet_id', walletId)
      .order('created_at', { ascending: false })
      .limit(limit)

    if (error) throw error
    return data || []
  } catch (error) {
    console.error('Error fetching wallet transactions:', error)
    throw error
  }
}

/**
 * Get wallet transactions with filters and pagination
 */
export async function getWalletTransactionsWithFilters({ walletId, page = 1, pageSize = 50, type = null, startDate = null, endDate = null }) {
  try {
    let query = supabase
      .from('transaction')
      .select('*', { count: 'exact' })
      .eq('wallet_id', walletId)
      .order('created_at', { ascending: false })

    // Apply filters
    if (type) {
      query = query.eq('type', type)
    }
    if (startDate) {
      query = query.gte('created_at', startDate)
    }
    if (endDate) {
      // Include entire end date
      const end = new Date(endDate)
      end.setHours(23, 59, 59, 999)
      query = query.lte('created_at', end.toISOString())
    }

    // Apply pagination
    const from = (page - 1) * pageSize
    const to = from + pageSize - 1
    query = query.range(from, to)

    const { data, error, count } = await query

    if (error) throw error

    return {
      data: data || [],
      total: count || 0
    }
  } catch (error) {
    console.error('Error fetching wallet transactions with filters:', error)
    throw error
  }
}

/**
 * Helper function to get user name from wallet
 */
export function getUserName(wallet) {
  if (wallet.user) {
    return `${wallet.user.first_name} ${wallet.user.last_name}`
  }
  if (wallet.driver?.user) {
    return `${wallet.driver.user.first_name} ${wallet.driver.user.last_name}`
  }
  if (wallet.passenger?.user) {
    return `${wallet.passenger.user.first_name} ${wallet.passenger.user.last_name}`
  }
  return 'Unknown User'
}

/**
 * Helper function to get user email from wallet
 */
export function getUserEmail(wallet) {
  if (wallet.user) {
    return wallet.user.email
  }
  if (wallet.driver?.user) {
    return wallet.driver.user.email
  }
  if (wallet.passenger?.user) {
    return wallet.passenger.user.email
  }
  return 'N/A'
}

/**
 * Helper function to get wallet owner type
 */
export function getWalletOwnerType(wallet) {
  if (wallet.driver_id) {
    return 'Driver'
  }
  if (wallet.passenger_id) {
    return 'Passenger'
  }
  if (wallet.user_id) {
    return 'User'
  }
  return 'Unknown'
}

/**
 * Export all wallets to CSV
 */
export async function exportWalletsToCSV() {
  try {
    // Fetch all wallets with user information
    const { data, error } = await supabase
      .from('wallet')
      .select(`
        *,
        user:user_id (
          id,
          first_name,
          last_name,
          email,
          phone_number
        ),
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
        passenger:passenger_id (
          id,
          user:user_id (
            id,
            first_name,
            last_name,
            email,
            phone_number
          )
        )
      `)
      .order('created_at', { ascending: false })

    if (error) throw error

    if (!data || data.length === 0) {
      return 'No data to export'
    }

    const headers = [
      'Wallet ID',
      'Owner Type',
      'User ID',
      'First Name',
      'Last Name',
      'Email',
      'Phone Number',
      'Balance',
      'Is Active',
      'Created At',
      'Updated At'
    ]

    const rows = data.map(wallet => {
      const ownerType = getWalletOwnerType(wallet)
      const userName = getUserName(wallet)
      const userEmail = getUserEmail(wallet)
      let userId = ''
      let phoneNumber = ''

      if (wallet.user) {
        userId = wallet.user.id
        phoneNumber = wallet.user.phone_number || ''
      } else if (wallet.driver?.user) {
        userId = wallet.driver.user.id
        phoneNumber = wallet.driver.user.phone_number || ''
      } else if (wallet.passenger?.user) {
        userId = wallet.passenger.user.id
        phoneNumber = wallet.passenger.user.phone_number || ''
      }

      const nameParts = userName.split(' ')
      const firstName = nameParts[0] || ''
      const lastName = nameParts.slice(1).join(' ') || ''

      return [
        wallet.id,
        ownerType,
        userId,
        firstName,
        lastName,
        userEmail,
        phoneNumber,
        wallet.balance || '0',
        wallet.is_active ? 'Yes' : 'No',
        wallet.created_at || '',
        wallet.updated_at || ''
      ]
    })

    const csvContent = [
      headers.join(','),
      ...rows.map(row => row.map(cell => `"${String(cell).replace(/"/g, '""')}"`).join(','))
    ].join('\n')

    return csvContent
  } catch (error) {
    console.error('Error exporting wallets:', error)
    throw error
  }
}

/**
 * Export wallet transactions to CSV
 */
export async function exportWalletTransactionsToCSV(walletId, filters = {}) {
  try {
    // Fetch wallet with user info
    const wallet = await fetchWalletById(walletId)
    
    // Get all transactions (or filtered if filters provided)
    let transactions
    if (filters.type || filters.startDate || filters.endDate) {
      // Use filtered query
      const result = await getWalletTransactionsWithFilters({
        walletId,
        page: 1,
        pageSize: 10000, // Get all filtered results
        type: filters.type || null,
        startDate: filters.startDate || null,
        endDate: filters.endDate || null
      })
      transactions = result.data
    } else {
      // Get all transactions
      transactions = await getWalletTransactions(walletId, 10000)
    }

    if (!transactions || transactions.length === 0) {
      return 'No data to export'
    }

    const ownerName = getUserName(wallet)
    const ownerEmail = getUserEmail(wallet)
    const ownerType = getWalletOwnerType(wallet)

    const headers = [
      'Transaction ID',
      'Wallet ID',
      'Owner Name',
      'Owner Email',
      'Owner Type',
      'Type',
      'Amount',
      'Balance Before',
      'Balance After',
      'Description',
      'Reference',
      'Trip ID',
      'Related Wallet ID',
      'Created At'
    ]

    const rows = transactions.map(txn => [
      txn.id,
      walletId,
      ownerName,
      ownerEmail,
      ownerType,
      txn.type || '',
      txn.amount || '0',
      txn.balance_before || '0',
      txn.balance_after || '0',
      txn.description || '',
      txn.reference || '',
      txn.trip_id || '',
      txn.related_wallet_id || '',
      txn.created_at || ''
    ])

    const csvContent = [
      headers.join(','),
      ...rows.map(row => row.map(cell => `"${String(cell).replace(/"/g, '""')}"`).join(','))
    ].join('\n')

    return csvContent
  } catch (error) {
    console.error('Error exporting wallet transactions:', error)
    throw error
  }
}

