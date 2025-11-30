import { supabase } from './supabase'

/**
 * Fetch all withdrawal requests with optional filters
 */
export async function fetchWithdrawalRequests({ status = null, limit = null, startDate = null, endDate = null } = {}) {
  try {
    let query = supabase
      .from('withdrawal_request')
      .select(`
        *,
        user:user_id(*),
        wallet:wallet_id(*),
        admin:admin_id(*)
      `)
      .order('created_at', { ascending: false })

    if (status) {
      query = query.eq('status', status)
    }

    if (startDate) {
      query = query.gte('created_at', startDate.toISOString())
    }

    if (endDate) {
      query = query.lte('created_at', endDate.toISOString())
    }

    if (limit) {
      query = query.limit(limit)
    }

    const { data, error } = await query

    if (error) throw error
    return data || []
  } catch (error) {
    console.error('Error fetching withdrawal requests:', error)
    throw error
  }
}

/**
 * Get a single withdrawal request by ID
 */
export async function getWithdrawalRequestById(id) {
  try {
    const { data, error } = await supabase
      .from('withdrawal_request')
      .select(`
        *,
        user:user_id(*),
        wallet:wallet_id(*),
        admin:admin_id(*)
      `)
      .eq('id', id)
      .single()

    if (error) throw error
    return data
  } catch (error) {
    console.error('Error fetching withdrawal request:', error)
    throw error
  }
}

/**
 * Approve a withdrawal request
 */
export async function approveWithdrawalRequest(id, adminId, notes = null) {
  try {
    const { data, error } = await supabase
      .from('withdrawal_request')
      .update({
        status: 'approved',
        admin_id: adminId,
        admin_notes: notes,
        processed_at: new Date().toISOString(),
        updated_at: new Date().toISOString()
      })
      .eq('id', id)
      .select()
      .single()

    if (error) throw error
    return data
  } catch (error) {
    console.error('Error approving withdrawal request:', error)
    throw error
  }
}

/**
 * Reject a withdrawal request
 */
export async function rejectWithdrawalRequest(id, adminId, notes = null) {
  try {
    const { data, error } = await supabase
      .from('withdrawal_request')
      .update({
        status: 'rejected',
        admin_id: adminId,
        admin_notes: notes,
        processed_at: new Date().toISOString(),
        updated_at: new Date().toISOString()
      })
      .eq('id', id)
      .select()
      .single()

    if (error) throw error
    return data
  } catch (error) {
    console.error('Error rejecting withdrawal request:', error)
    throw error
  }
}

/**
 * Complete a withdrawal request (deduct funds from wallet)
 */
export async function completeWithdrawalRequest(id) {
  try {
    // First get the request
    const { data: request, error: fetchError } = await supabase
      .from('withdrawal_request')
      .select('*')
      .eq('id', id)
      .single()

    if (fetchError) throw fetchError

    if (request.status !== 'approved') {
      throw new Error('Only approved requests can be completed')
    }

    // Get wallet
    const { data: wallet, error: walletError } = await supabase
      .from('wallet')
      .select('*')
      .eq('id', request.wallet_id)
      .single()

    if (walletError) throw walletError

    const currentBalance = wallet.balance || 0
    if (currentBalance < request.amount) {
      throw new Error('Insufficient wallet balance')
    }

    // Update wallet balance
    const newBalance = currentBalance - request.amount
    const { error: updateError } = await supabase
      .from('wallet')
      .update({
        balance: newBalance,
        updated_at: new Date().toISOString()
      })
      .eq('id', request.wallet_id)

    if (updateError) throw updateError

    // Create withdrawal transaction
    const { error: transactionError } = await supabase
      .from('transaction')
      .insert({
        wallet_id: request.wallet_id,
        amount: request.amount,
        type: 'withdrawal',
        description: `Cash withdrawal - Request #${request.id}`,
        balance_before: currentBalance,
        balance_after: newBalance,
        created_at: new Date().toISOString()
      })

    if (transactionError) throw transactionError

    // Update request status to completed
    const { data, error: statusError } = await supabase
      .from('withdrawal_request')
      .update({
        status: 'completed',
        updated_at: new Date().toISOString()
      })
      .eq('id', id)
      .select()
      .single()

    if (statusError) throw statusError
    return data
  } catch (error) {
    console.error('Error completing withdrawal request:', error)
    throw error
  }
}

/**
 * Get pending withdrawal requests count
 */
export async function getPendingWithdrawalCount() {
  try {
    const { count, error } = await supabase
      .from('withdrawal_request')
      .select('*', { count: 'exact', head: true })
      .eq('status', 'pending')

    if (error) throw error
    return count || 0
  } catch (error) {
    console.error('Error getting pending withdrawal count:', error)
    return 0
  }
}

