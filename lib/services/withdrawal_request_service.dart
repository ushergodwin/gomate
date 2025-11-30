import 'package:flutter/foundation.dart';
import 'package:gomate/models/models.dart';
import 'package:gomate/repositories/withdrawal_request_repository.dart';

class WithdrawalRequestService {
  final WithdrawalRequestRepository _repository = WithdrawalRequestRepository();

  /// Create a withdrawal request
  Future<WithdrawalRequest> createRequest({
    required int walletId,
    required int userId,
    required double amount,
  }) async {
    try {
      // Validate amount
      if (amount <= 0) {
        throw Exception('Withdrawal amount must be greater than 0');
      }

      if (amount < 1000) {
        throw Exception('Minimum withdrawal amount is UGX 1,000');
      }

      return await _repository.createRequest(
        walletId: walletId,
        userId: userId,
        amount: amount,
      );
    } catch (e) {
      if (kDebugMode) {
        print('Error creating withdrawal request: $e');
      }
      rethrow;
    }
  }

  /// Get user's withdrawal requests
  Future<List<WithdrawalRequest>> getUserRequests(int userId) async {
    return await _repository.getUserRequests(userId);
  }

  /// Get all withdrawal requests (for admin)
  Future<List<WithdrawalRequest>> getAllRequests({
    String? status,
    int? limit,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    return await _repository.getAllRequests(
      status: status,
      limit: limit,
      startDate: startDate,
      endDate: endDate,
    );
  }

  /// Get a single withdrawal request
  Future<WithdrawalRequest?> getRequestById(int requestId) async {
    return await _repository.getRequestById(requestId);
  }

  /// Approve a withdrawal request (admin only)
  Future<bool> approveRequest({
    required int requestId,
    required int adminId,
    String? notes,
  }) async {
    try {
      // Verify request exists and is pending
      final request = await _repository.getRequestById(requestId);
      if (request == null) {
        throw Exception('Withdrawal request not found');
      }

      if (request.status != 'pending') {
        throw Exception('Only pending requests can be approved');
      }

      return await _repository.approveRequest(
        requestId: requestId,
        adminId: adminId,
        notes: notes,
      );
    } catch (e) {
      if (kDebugMode) {
        print('Error approving withdrawal request: $e');
      }
      rethrow;
    }
  }

  /// Reject a withdrawal request (admin only)
  Future<bool> rejectRequest({
    required int requestId,
    required int adminId,
    String? notes,
  }) async {
    try {
      // Verify request exists and is pending
      final request = await _repository.getRequestById(requestId);
      if (request == null) {
        throw Exception('Withdrawal request not found');
      }

      if (request.status != 'pending') {
        throw Exception('Only pending requests can be rejected');
      }

      return await _repository.rejectRequest(
        requestId: requestId,
        adminId: adminId,
        notes: notes,
      );
    } catch (e) {
      if (kDebugMode) {
        print('Error rejecting withdrawal request: $e');
      }
      rethrow;
    }
  }

  /// Complete a withdrawal request (deduct funds)
  Future<bool> completeRequest(int requestId) async {
    return await _repository.completeRequest(requestId);
  }

  /// Cancel a pending request (by user)
  Future<bool> cancelRequest(int requestId, int userId) async {
    return await _repository.cancelRequest(requestId, userId);
  }

  /// Get pending requests count (for admin dashboard)
  Future<int> getPendingCount() async {
    try {
      final requests = await _repository.getAllRequests(status: 'pending');
      return requests.length;
    } catch (e) {
      if (kDebugMode) {
        print('Error getting pending count: $e');
      }
      return 0;
    }
  }
}

