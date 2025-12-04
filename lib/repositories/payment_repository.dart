import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:gomate/models/models.dart';
import 'package:gomate/config/supabase_client.dart';
import 'package:gomate/utils/phone_formatter.dart';
import 'package:gomate/services/wallet_service.dart';
import 'package:gomate/repositories/service_fee_repository.dart';
import 'package:http/http.dart' as http;

class PaymentRepository {
  static const String _baseUrl = 'https://cinemaug.com/make-payment/';
  static const String _token =
      'ZLFQAlxcbFC4MMK4rMyBqyRmMVcqU84WRjbw9UJIJaX0BPB3jbd7S0WqZqekDS08';
  final WalletService _walletService = WalletService();
  final ServiceFeeRepository _serviceFeeRepository = ServiceFeeRepository();

  Future<Payment> createPayment({
    required int tripId,
    required int passengerId,
    required String phoneNumber,
    required int amount,
    Function(int paymentId, int tripId, double amount)? onPaymentCompleted,
  }) async {
    try {
      // Format phone number to standard format
      final formattedPhoneNumber =
          PhoneFormatter.formatPhoneNumber(phoneNumber);

      // Create payment record in database
      final paymentResponse = await supabase
          .from('payment')
          .insert({
            'trip_id': tripId,
            'passenger_id': passengerId,
            'status': 'pending',
            'amount': amount,
            'currency': 'UGX',
            'phone_number': formattedPhoneNumber,
            'created_at': DateTime.now().toIso8601String(),
          })
          .select()
          .single();

      final payment = Payment.fromJson(paymentResponse);

      // Send payment request to payment gateway
      final response = await http.post(
        Uri.parse(_baseUrl),
        headers: {
          'Authorization': 'Bearer $_token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'phone_number':
              formattedPhoneNumber, // Use test number for payment gateway
          'amount': amount.toString(),
          'currency': 'UGX',
        }),
      );

      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);
        if (responseData['status'] == 'new') {
          // Update payment record with payment ID
          await supabase.from('payment').update({
            'payment_id': responseData['id'].toString(),
          }).eq('id', payment.id);

          // Start polling for payment status
          _pollPaymentStatus(
            payment.id, 
            responseData['id'].toString(),
            onPaymentCompleted: onPaymentCompleted,
          );
        } else {
          throw Exception(
              'Payment request failed: ${responseData['error_message']}');
        }
      } else {
        throw Exception(
            'Failed to create payment request: ${response.statusCode}');
      }

      return payment;
    } catch (e) {
      debugPrint('Error creating payment: $e');
      throw Exception('Failed to create payment: $e');
    }
  }

  Future<void> _pollPaymentStatus(
      int paymentId, 
      String paymentGatewayId,
      {Function(int paymentId, int tripId, double amount)? onPaymentCompleted}) async {
    Timer.periodic(const Duration(seconds: 10), (timer) async {
      try {
        final response = await http.get(
          Uri.parse('$_baseUrl/?id=$paymentGatewayId'),
          headers: {
            'Authorization': 'Bearer $_token',
          },
        );

        if (response.statusCode == 200) {
          final responseData = jsonDecode(response.body);
          final status = responseData['status'];

          if (status == 'successful') {
            // Get payment details first to get amount
            final paymentData = await supabase
                .from('payment')
                .select('trip_id, wallet_id, payment_type, amount')
                .eq('id', paymentId)
                .single();

            final paymentType = paymentData['payment_type'] as String?;
            
            if (paymentType == 'wallet_topup' && paymentData['wallet_id'] != null) {
              // Handle wallet top-up - this will be handled by the callback
              // The callback will credit the wallet
              // Update payment status after wallet is credited
              await supabase.from('payment').update({
                'status': 'completed',
              }).eq('id', paymentId);
            } else if (paymentData['trip_id'] != null) {
              // Get full payment record and trip pair to determine payment method
              final fullPayment = await supabase
                  .from('payment')
                  .select()
                  .eq('id', paymentId)
                  .single();
              
              final payment = Payment.fromJson(fullPayment);
              
              // Get trip pair to determine payment method
              if (payment.passengerId != null && payment.tripId != null) {
                final tripPairResponse = await supabase
                    .from('trip_pair')
                    .select('payment_method, driver_id')
                    .eq('trip_id', payment.tripId!)
                    .eq('passenger_id', payment.passengerId!)
                    .maybeSingle();
                
                if (tripPairResponse != null) {
                  final paymentMethod = tripPairResponse['payment_method'] as String?;
                  final driverId = tripPairResponse['driver_id'] as int?;
                  
                  if (driverId != null) {
                    // Get service fee config
                    try {
                      final serviceFeeConfig = await _serviceFeeRepository.fetchServiceFeeConfig();
                      
                      // Process payment using centralized method - CREDIT WALLETS FIRST
                      // This must succeed before marking payment as completed
                      await _walletService.processCompletedTripPayment(
                        payment: payment,
                        tripId: payment.tripId!,
                        driverId: driverId,
                        passengerId: payment.passengerId,
                        paymentMethod: paymentMethod,
                        serviceFeeConfig: serviceFeeConfig,
                      );
                      debugPrint('Payment ${paymentId} processed successfully via centralized method');
                      
                      // Only update payment and trip status AFTER wallets are successfully credited
                      await supabase.from('payment').update({
                        'status': 'completed',
                      }).eq('id', paymentId);
                      
                      await supabase.from('trip').update({
                        'payment_status': 'completed',
                      }).eq('id', paymentData['trip_id']);
                      
                    } catch (e) {
                      debugPrint('ERROR: Failed to process payment ${paymentId} and credit wallets: $e');
                      debugPrint('Stack trace: ${StackTrace.current}');
                      // Payment status remains 'pending' until wallet crediting succeeds
                      // This ensures we can retry the wallet crediting later if needed
                      throw Exception('Failed to credit wallets for payment $paymentId: $e');
                    }
                  } else {
                    debugPrint('WARNING: Driver ID is null for payment ${paymentId}. Cannot process wallet crediting.');
                    // Still mark payment as completed even if we can't credit wallets
                    // (this is a data integrity issue that should be investigated)
                    await supabase.from('payment').update({
                      'status': 'completed',
                    }).eq('id', paymentId);
                  }
                } else {
                  debugPrint('WARNING: Trip pair not found for payment ${paymentId} (trip_id: ${payment.tripId}, passenger_id: ${payment.passengerId}). Cannot process wallet crediting.');
                  // Still mark payment as completed even if we can't credit wallets
                  // (this is a data integrity issue that should be investigated)
                  await supabase.from('payment').update({
                    'status': 'completed',
                  }).eq('id', paymentId);
                }
              } else {
                debugPrint('WARNING: Payment ${paymentId} missing trip_id or passenger_id. Cannot process wallet crediting.');
                // Still mark payment as completed even if we can't credit wallets
                await supabase.from('payment').update({
                  'status': 'completed',
                }).eq('id', paymentId);
              }

              // Call callback if provided (for UI updates)
              if (onPaymentCompleted != null) {
                final tripId = paymentData['trip_id'] as int;
                final amount = (paymentData['amount'] as num).toDouble();
                try {
                  onPaymentCompleted(paymentId, tripId, amount);
                } catch (e) {
                  debugPrint('Error in payment completed callback: $e');
                }
              }
            } else {
              // For non-trip payments, just update status
              await supabase.from('payment').update({
                'status': 'completed',
              }).eq('id', paymentId);
            }

            timer.cancel();
          } else if (status == 'failed' || status == 'expired') {
            await supabase.from('payment').update({
              'status': status,
            }).eq('id', paymentId);

            timer.cancel();
          }
        }
      } catch (e) {
        debugPrint('Error polling payment status: $e');
        timer.cancel();
      }
    });
  }

  Future<Payment> checkPaymentStatus(int paymentId) async {
    try {
      // Get the payment record from Supabase
      final response =
          await supabase.from('payment').select().eq('id', paymentId).single();

      // Create a Payment object from the response
      final payment = Payment.fromJson(response);

      // In a real implementation, you would check the status from the payment gateway
      // For this demo, we'll just simulate a status check by returning the current status

      return payment;
    } catch (e) {
      debugPrint('Error checking payment status: $e');
      throw Exception('Failed to check payment status: $e');
    }
  }

  // Add methods for admin transaction management

  Future<List<Payment>> getAllPayments() async {
    try {
      final response = await supabase
          .from('payment')
          .select()
          .order('created_at', ascending: false);

      return (response as List).map((json) => Payment.fromJson(json)).toList();
    } catch (e) {
      debugPrint('Error getting all payments: $e');
      throw Exception('Failed to get all payments: $e');
    }
  }

  Future<void> deletePayment(int id) async {
    try {
      await supabase.from('payment').delete().eq('id', id);
    } catch (e) {
      debugPrint('Error deleting payment: $e');
      throw Exception('Failed to delete payment: $e');
    }
  }

  Future<void> updatePaymentStatus(int id, String status) async {
    try {
      await supabase.from('payment').update({
        'status': status,
      }).eq('id', id);

      // If payment is completed, also update the trip payment status (only for trip payments)
      if (status == 'completed') {
        final payment = await supabase
            .from('payment')
            .select('trip_id, payment_type')
            .eq('id', id)
            .single();

        // Only update trip payment status if it's a trip payment
        if (payment['trip_id'] != null && 
            (payment['payment_type'] == null || payment['payment_type'] == 'trip')) {
          await supabase.from('trip').update({
            'payment_status': 'completed',
          }).eq('id', payment['trip_id']);
        }
      }
    } catch (e) {
      debugPrint('Error updating payment status: $e');
      throw Exception('Failed to update payment status: $e');
    }
  }

  Future<Passenger> getPassengerForPayment(int passengerId) async {
    try {
      final response = await supabase
          .from('passenger')
          .select('*, user:user_id(*)')
          .eq('id', passengerId)
          .single();

      return Passenger.fromJson(response);
    } catch (e) {
      debugPrint('Error getting passenger for payment: $e');
      throw Exception('Failed to get passenger: $e');
    }
  }

  /// Get payment for a specific trip and passenger
  Future<Payment?> getPaymentForTripPair({
    required int tripId,
    required int passengerId,
  }) async {
    try {
      final response = await supabase
          .from('payment')
          .select()
          .eq('trip_id', tripId)
          .eq('passenger_id', passengerId)
          .order('created_at', ascending: false)
          .limit(1)
          .maybeSingle();

      if (response == null) {
        return null;
      }

      return Payment.fromJson(response);
    } catch (e) {
      debugPrint('Error getting payment for trip pair: $e');
      return null;
    }
  }

  /// Create wallet top-up payment
  Future<Payment> createWalletTopUpPayment({
    required int walletId,
    required int userId,
    required String phoneNumber,
    required int amount,
    Function(int paymentId)? onSuccess,
  }) async {
    try {
      // Format phone number to standard format
      final formattedPhoneNumber =
          PhoneFormatter.formatPhoneNumber(phoneNumber);

      // Create payment record in database
      // Note: trip_id and passenger_id are null for wallet top-ups
      final paymentResponse = await supabase
          .from('payment')
          .insert({
            'wallet_id': walletId,
            'trip_id': null,
            'passenger_id': null,
            'status': 'pending',
            'amount': amount,
            'currency': 'UGX',
            'phone_number': formattedPhoneNumber,
            'payment_type': 'wallet_topup',
            'created_at': DateTime.now().toIso8601String(),
          })
          .select()
          .single();

      final payment = Payment.fromJson(paymentResponse);

      // Send payment request to payment gateway
      final response = await http.post(
        Uri.parse(_baseUrl),
        headers: {
          'Authorization': 'Bearer $_token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'phone_number': formattedPhoneNumber,
          'amount': amount.toString(),
          'currency': 'UGX',
        }),
      );

      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);
        if (responseData['status'] == 'new') {
          // Update payment record with payment ID
          await supabase.from('payment').update({
            'payment_id': responseData['id'].toString(),
          }).eq('id', payment.id);

          // Start polling for payment status with callback
          _pollWalletTopUpStatus(
            payment.id,
            responseData['id'].toString(),
            walletId,
            onSuccess,
          );
        } else {
          throw Exception(
              'Payment request failed: ${responseData['error_message']}');
        }
      } else {
        throw Exception(
            'Failed to create payment request: ${response.statusCode}');
      }

      return payment;
    } catch (e) {
      debugPrint('Error creating wallet top-up payment: $e');
      throw Exception('Failed to create wallet top-up payment: $e');
    }
  }

  Future<void> _pollWalletTopUpStatus(
    int paymentId,
    String paymentGatewayId,
    int walletId,
    Function(int paymentId)? onSuccess,
  ) async {
    Timer.periodic(const Duration(seconds: 10), (timer) async {
      try {
        final response = await http.get(
          Uri.parse('$_baseUrl/?id=$paymentGatewayId'),
          headers: {
            'Authorization': 'Bearer $_token',
          },
        );

        if (response.statusCode == 200) {
          final responseData = jsonDecode(response.body);
          final status = responseData['status'];

          if (status == 'successful') {
            // Update payment status
            await supabase.from('payment').update({
              'status': 'completed',
            }).eq('id', paymentId);

            // Call success callback to credit wallet
            if (onSuccess != null) {
              onSuccess(paymentId);
            }

            timer.cancel();
          } else if (status == 'failed' || status == 'expired') {
            await supabase.from('payment').update({
              'status': status,
            }).eq('id', paymentId);

            timer.cancel();
          }
        }
      } catch (e) {
        debugPrint('Error polling wallet top-up payment status: $e');
        timer.cancel();
      }
    });
  }
}
