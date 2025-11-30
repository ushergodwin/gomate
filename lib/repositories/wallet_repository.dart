import 'package:flutter/foundation.dart';
import 'package:gomate/models/models.dart';
import 'package:gomate/config/supabase_client.dart';
import 'package:gomate/repositories/auth_repository.dart';
import 'dart:convert';
import 'package:crypto/crypto.dart';

class WalletRepository {
  /// Get wallet by user ID (checks both driver and passenger)
  Future<Wallet?> getWalletByUserId(int userId) async {
    try {
      // Try to get by user_id first (for app wallet or direct user wallet)
      var response = await supabase
          .from('wallet')
          .select()
          .eq('user_id', userId)
          .maybeSingle();

      if (response != null) {
        return Wallet.fromJson(response);
      }

      // Try to get by driver_id
      final authRepo = AuthRepository();
      final driver = await authRepo.getDriver(userId);
      if (driver != null) {
        response = await supabase
            .from('wallet')
            .select()
            .eq('driver_id', driver.id)
            .maybeSingle();

        if (response != null) {
          return Wallet.fromJson(response);
        }
      }

      // Try to get by passenger_id
      final passenger = await authRepo.getPassenger(userId);
      if (passenger != null) {
        response = await supabase
            .from('wallet')
            .select()
            .eq('passenger_id', passenger.id)
            .maybeSingle();

        if (response != null) {
          return Wallet.fromJson(response);
        }
      }

      return null;
    } catch (e) {
      if (kDebugMode) {
        print('Error getting wallet by user ID: $e');
      }
      return null;
    }
  }

  /// Get wallet by driver ID
  Future<Wallet?> getWalletByDriverId(int driverId) async {
    try {
      final response = await supabase
          .from('wallet')
          .select()
          .eq('driver_id', driverId)
          .maybeSingle();

      if (response == null) return null;
      return Wallet.fromJson(response);
    } catch (e) {
      if (kDebugMode) {
        print('Error getting wallet by driver ID: $e');
      }
      return null;
    }
  }

  /// Get wallet by passenger ID
  Future<Wallet?> getWalletByPassengerId(int passengerId) async {
    try {
      final response = await supabase
          .from('wallet')
          .select()
          .eq('passenger_id', passengerId)
          .maybeSingle();

      if (response == null) return null;
      return Wallet.fromJson(response);
    } catch (e) {
      if (kDebugMode) {
        print('Error getting wallet by passenger ID: $e');
      }
      return null;
    }
  }

  /// Get wallet by ID
  Future<Wallet?> getWalletById(int walletId) async {
    try {
      final response = await supabase
          .from('wallet')
          .select()
          .eq('id', walletId)
          .single();

      return Wallet.fromJson(response);
    } catch (e) {
      if (kDebugMode) {
        print('Error getting wallet by ID: $e');
      }
      return null;
    }
  }

  /// Create wallet for user (driver or passenger)
  Future<Wallet> createWallet({
    required int userId,
    required String pin,
    int? driverId,
    int? passengerId,
  }) async {
    try {
      // Hash the PIN
      final pinHash = _hashPin(pin);

      final response = await supabase.from('wallet').insert({
        'user_id': userId,
        'driver_id': driverId,
        'passenger_id': passengerId,
        'balance': 0.0,
        'pin_hash': pinHash,
        'is_active': true,
        'created_at': DateTime.now().toIso8601String(),
        'updated_at': DateTime.now().toIso8601String(),
      }).select().single();

      return Wallet.fromJson(response);
    } catch (e) {
      if (kDebugMode) {
        print('Error creating wallet: $e');
      }
      throw Exception('Failed to create wallet: $e');
    }
  }

  /// Validate PIN by checking hash
  Future<bool> validatePin(int walletId, String pin) async {
    try {
      final wallet = await supabase
          .from('wallet')
          .select('pin_hash')
          .eq('id', walletId)
          .single();

      final storedHash = wallet['pin_hash'] as String?;
      if (storedHash == null) return false;

      final inputHash = _hashPin(pin);
      return storedHash == inputHash;
    } catch (e) {
      if (kDebugMode) {
        print('Error validating PIN: $e');
      }
      return false;
    }
  }

  /// Update wallet balance
  Future<Wallet> updateBalance({
    required int walletId,
    required double newBalance,
  }) async {
    try {
      final response = await supabase
          .from('wallet')
          .update({
            'balance': newBalance,
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('id', walletId)
          .select()
          .single();

      return Wallet.fromJson(response);
    } catch (e) {
      if (kDebugMode) {
        print('Error updating balance: $e');
      }
      throw Exception('Failed to update balance: $e');
    }
  }

  /// Create transaction record
  Future<Transaction> createTransaction({
    required int walletId,
    required double amount,
    required TransactionType type,
    required String description,
    int? relatedWalletId,
    int? tripId,
    String? reference,
    required double balanceBefore,
    required double balanceAfter,
  }) async {
    try {
      final response = await supabase.from('transaction').insert({
        'wallet_id': walletId,
        'amount': amount,
        'type': type.value,
        'description': description,
        'related_wallet_id': relatedWalletId,
        'trip_id': tripId,
        'reference': reference,
        'balance_before': balanceBefore,
        'balance_after': balanceAfter,
        'created_at': DateTime.now().toIso8601String(),
      }).select().single();

      return Transaction.fromJson(response);
    } catch (e) {
      if (kDebugMode) {
        print('Error creating transaction: $e');
      }
      throw Exception('Failed to create transaction: $e');
    }
  }

  /// Get transactions for a wallet
  Future<List<Transaction>> getWalletTransactions(
    int walletId, {
    int? limit,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      dynamic query = supabase
          .from('transaction')
          .select()
          .eq('wallet_id', walletId);

      if (startDate != null) {
        query = query.gte('created_at', startDate.toIso8601String());
      }

      if (endDate != null) {
        query = query.lte('created_at', endDate.toIso8601String());
      }

      query = query.order('created_at', ascending: false);

      if (limit != null) {
        query = query.limit(limit);
      }

      final response = await query;
      return (response as List)
          .map((json) => Transaction.fromJson(json))
          .toList();
    } catch (e) {
      if (kDebugMode) {
        print('Error getting transactions: $e');
      }
      return [];
    }
  }

  /// Get app wallet by ID
  Future<Wallet?> getAppWallet(int appWalletId) async {
    try {
      final response = await supabase
          .from('wallet')
          .select()
          .eq('id', appWalletId)
          .maybeSingle();

      if (response == null) return null;
      return Wallet.fromJson(response);
    } catch (e) {
      if (kDebugMode) {
        print('Error getting app wallet: $e');
      }
      return null;
    }
  }

  /// Reset PIN for wallet
  Future<bool> resetPin({
    required int walletId,
    required String newPin,
  }) async {
    try {
      final pinHash = _hashPin(newPin);
      
      await supabase
          .from('wallet')
          .update({
            'pin_hash': pinHash,
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('id', walletId);

      return true;
    } catch (e) {
      if (kDebugMode) {
        print('Error resetting PIN: $e');
      }
      return false;
    }
  }

  /// Hash PIN using SHA-256
  String _hashPin(String pin) {
    final bytes = utf8.encode(pin);
    final digest = sha256.convert(bytes);
    return digest.toString();
  }
}

