import 'package:flutter/foundation.dart';
import 'package:gomate/models/models.dart';
import 'package:gomate/config/supabase_client.dart';

class WithdrawalRequestRepository {
  /// Create a new withdrawal request
  Future<WithdrawalRequest> createRequest({
    required int walletId,
    required int userId,
    required double amount,
  }) async {
    try {
      // Verify wallet exists and belongs to user
      final wallet = await supabase
          .from('wallet')
          .select()
          .eq('id', walletId)
          .maybeSingle();

      if (wallet == null) {
        throw Exception('Wallet not found');
      }

      // Check if wallet belongs to user (check user_id, driver_id, or passenger_id)
      final walletUserId = wallet['user_id'] as int?;
      final walletDriverId = wallet['driver_id'] as int?;
      final walletPassengerId = wallet['passenger_id'] as int?;

      // Get user's driver or passenger ID
      final userDriver = await supabase
          .from('driver')
          .select('id')
          .eq('user_id', userId)
          .maybeSingle();

      final userPassenger = await supabase
          .from('passenger')
          .select('id')
          .eq('user_id', userId)
          .maybeSingle();

      final isOwner = walletUserId == userId ||
          (userDriver != null && walletDriverId == userDriver['id']) ||
          (userPassenger != null && walletPassengerId == userPassenger['id']);

      if (!isOwner) {
        throw Exception('Wallet does not belong to this user');
      }

      // Check wallet balance
      final balance = (wallet['balance'] as num?)?.toDouble() ?? 0.0;
      if (balance < amount) {
        throw Exception('Insufficient wallet balance');
      }

      // Check for pending requests
      final pendingRequests = await supabase
          .from('withdrawal_request')
          .select()
          .eq('wallet_id', walletId)
          .eq('status', 'pending');

      if (pendingRequests.isNotEmpty) {
        throw Exception('You already have a pending withdrawal request');
      }

      // Create the request
      final response = await supabase
          .from('withdrawal_request')
          .insert({
            'wallet_id': walletId,
            'user_id': userId,
            'amount': amount,
            'status': 'pending',
            'requested_at': DateTime.now().toIso8601String(),
            'created_at': DateTime.now().toIso8601String(),
            'updated_at': DateTime.now().toIso8601String(),
          })
          .select()
          .single();

      return WithdrawalRequest.fromJson(response);
    } catch (e) {
      if (kDebugMode) {
        print('Error creating withdrawal request: $e');
      }
      rethrow;
    }
  }

  /// Get withdrawal requests for a user
  Future<List<WithdrawalRequest>> getUserRequests(int userId) async {
    try {
      final response = await supabase
          .from('withdrawal_request')
          .select('*, wallet:wallet_id(*)')
          .eq('user_id', userId)
          .order('created_at', ascending: false);

      return (response as List)
          .map((json) => WithdrawalRequest.fromJson(json))
          .toList();
    } catch (e) {
      if (kDebugMode) {
        print('Error getting user withdrawal requests: $e');
      }
      return [];
    }
  }

  /// Get withdrawal requests for a wallet
  Future<List<WithdrawalRequest>> getWalletRequests(int walletId) async {
    try {
      final response = await supabase
          .from('withdrawal_request')
          .select('*, user:user_id(*)')
          .eq('wallet_id', walletId)
          .order('created_at', ascending: false);

      return (response as List)
          .map((json) => WithdrawalRequest.fromJson(json))
          .toList();
    } catch (e) {
      if (kDebugMode) {
        print('Error getting wallet withdrawal requests: $e');
      }
      return [];
    }
  }

  /// Get all withdrawal requests (for admin)
  Future<List<WithdrawalRequest>> getAllRequests({
    String? status,
    int? limit,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      dynamic query = supabase
          .from('withdrawal_request')
          .select('*, user:user_id(*), wallet:wallet_id(*), admin:admin_id(*)')
          .order('created_at', ascending: false);

      if (status != null) {
        query = query.eq('status', status);
      }

      if (startDate != null) {
        query = query.gte('created_at', startDate.toIso8601String());
      }

      if (endDate != null) {
        query = query.lte('created_at', endDate.toIso8601String());
      }

      if (limit != null) {
        query = query.limit(limit);
      }

      final response = await query;
      return (response as List)
          .map((json) => WithdrawalRequest.fromJson(json))
          .toList();
    } catch (e) {
      if (kDebugMode) {
        print('Error getting all withdrawal requests: $e');
      }
      return [];
    }
  }

  /// Get a single withdrawal request by ID
  Future<WithdrawalRequest?> getRequestById(int requestId) async {
    try {
      final response = await supabase
          .from('withdrawal_request')
          .select('*, user:user_id(*), wallet:wallet_id(*), admin:admin_id(*)')
          .eq('id', requestId)
          .maybeSingle();

      if (response == null) return null;
      return WithdrawalRequest.fromJson(response);
    } catch (e) {
      if (kDebugMode) {
        print('Error getting withdrawal request: $e');
      }
      return null;
    }
  }

  /// Approve a withdrawal request
  Future<bool> approveRequest({
    required int requestId,
    required int adminId,
    String? notes,
  }) async {
    try {
      await supabase
          .from('withdrawal_request')
          .update({
            'status': 'approved',
            'admin_id': adminId,
            'admin_notes': notes,
            'processed_at': DateTime.now().toIso8601String(),
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('id', requestId);

      return true;
    } catch (e) {
      if (kDebugMode) {
        print('Error approving withdrawal request: $e');
      }
      return false;
    }
  }

  /// Reject a withdrawal request
  Future<bool> rejectRequest({
    required int requestId,
    required int adminId,
    String? notes,
  }) async {
    try {
      await supabase
          .from('withdrawal_request')
          .update({
            'status': 'rejected',
            'admin_id': adminId,
            'admin_notes': notes,
            'processed_at': DateTime.now().toIso8601String(),
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('id', requestId);

      return true;
    } catch (e) {
      if (kDebugMode) {
        print('Error rejecting withdrawal request: $e');
      }
      return false;
    }
  }

  /// Complete a withdrawal request (deduct funds from wallet)
  Future<bool> completeRequest(int requestId) async {
    try {
      // Get the request
      final request = await getRequestById(requestId);
      if (request == null) {
        throw Exception('Withdrawal request not found');
      }

      if (request.status != 'approved') {
        throw Exception('Only approved requests can be completed');
      }

      // Get wallet
      final wallet = await supabase
          .from('wallet')
          .select()
          .eq('id', request.walletId)
          .single();

      final currentBalance = (wallet['balance'] as num?)?.toDouble() ?? 0.0;

      if (currentBalance < request.amount) {
        throw Exception('Insufficient wallet balance');
      }

      // Update wallet balance
      final newBalance = currentBalance - request.amount;
      await supabase
          .from('wallet')
          .update({
            'balance': newBalance,
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('id', request.walletId);

      // Create withdrawal transaction
      await supabase.from('transaction').insert({
        'wallet_id': request.walletId,
        'amount': request.amount,
        'type': 'withdrawal',
        'description': 'Cash withdrawal - Request #${request.id}',
        'balance_before': currentBalance,
        'balance_after': newBalance,
        'created_at': DateTime.now().toIso8601String(),
      });

      // Update request status to completed
      await supabase
          .from('withdrawal_request')
          .update({
            'status': 'completed',
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('id', requestId);

      return true;
    } catch (e) {
      if (kDebugMode) {
        print('Error completing withdrawal request: $e');
      }
      rethrow;
    }
  }

  /// Cancel a pending request (by user)
  Future<bool> cancelRequest(int requestId, int userId) async {
    try {
      // Verify request belongs to user
      final request = await getRequestById(requestId);
      if (request == null) {
        throw Exception('Request not found');
      }

      if (request.userId != userId) {
        throw Exception('Unauthorized');
      }

      if (request.status != 'pending') {
        throw Exception('Only pending requests can be cancelled');
      }

      await supabase
          .from('withdrawal_request')
          .update({
            'status': 'rejected',
            'admin_notes': 'Cancelled by user',
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('id', requestId);

      return true;
    } catch (e) {
      if (kDebugMode) {
        print('Error cancelling withdrawal request: $e');
      }
      return false;
    }
  }
}

