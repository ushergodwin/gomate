import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:gomate/models/models.dart';
import 'package:gomate/repositories/trip_repository.dart';
import 'package:gomate/repositories/trip_pair_repository.dart';
import 'package:gomate/repositories/payment_repository.dart';
import 'package:gomate/repositories/wallet_repository.dart';
import 'package:gomate/repositories/auth_repository.dart';
import 'package:gomate/services/wallet_service.dart';
import 'package:gomate/providers/wallet_provider.dart';
import 'package:gomate/widgets/slider_button.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'dart:async';

// ignore: must_be_immutable
class StartTripScreen extends StatefulWidget {
  Trip trip;

  StartTripScreen({
    super.key,
    required this.trip,
  });

  @override
  State<StartTripScreen> createState() => _StartTripScreenState();
}

class _StartTripScreenState extends State<StartTripScreen> {
  bool _isLoading = false;
  bool _isActive = false;
  List<TripPassenger> _passengers = [];
  List<TripPair> _tripPairs = [];
  Map<int, Payment?> _pairPayments = {}; // Track payments for each pair
  Timer? _paymentStatusTimer; // Timer to poll payment status
  final TripRepository _tripRepository = TripRepository();
  final TripPairRepository _tripPairRepository = TripPairRepository();
  final PaymentRepository _paymentRepository = PaymentRepository();
  final WalletService _walletService = WalletService();
  final WalletRepository _walletRepository = WalletRepository();
  final AuthRepository _authRepository = AuthRepository();

  @override
  void initState() {
    super.initState();
    _isActive = widget.trip.tripStatus == 'in_progress';
    _loadData();
    // Start polling payment status
    _startPaymentStatusPolling();
  }

  @override
  void dispose() {
    _paymentStatusTimer?.cancel();
    super.dispose();
  }

  /// Start polling payment status periodically
  void _startPaymentStatusPolling() {
    _paymentStatusTimer?.cancel();
    _paymentStatusTimer = Timer.periodic(const Duration(seconds: 5), (timer) async {
      if (!mounted) {
        timer.cancel();
        return;
      }

      // Refresh payment status for all pairs
      bool hasUpdates = false;
      for (final pair in _tripPairs) {
        if (pair.passengerId != null) {
          final currentPayment = _pairPayments[pair.id];
          if (currentPayment != null && currentPayment.status == 'pending') {
            try {
              final updatedPayment = await _paymentRepository.getPaymentForTripPair(
                tripId: widget.trip.id,
                passengerId: pair.passengerId!,
              );
              
              if (updatedPayment != null && updatedPayment.status != currentPayment.status) {
                _pairPayments[pair.id] = updatedPayment;
                hasUpdates = true;

                // Wallet crediting is now handled centrally in PaymentRepository
              }
            } catch (e) {
              debugPrint('Error checking payment status for pair ${pair.id}: $e');
            }
          }
        }
      }

      if (hasUpdates && mounted) {
        setState(() {});
      }

      // Stop polling if all payments are completed or failed
      final allCompleted = _pairPayments.values.every((payment) => 
        payment == null || 
        payment.status == 'completed' || 
        payment.status == 'failed' || 
        payment.status == 'expired'
      );
      
      if (allCompleted) {
        timer.cancel();
      }
    });
  }

  /// Credit wallets when payment is completed
  /// NOTE: Wallet crediting is now handled centrally in PaymentRepository
  /// This method is kept for UI updates only
  Future<void> _creditWalletsForPayment(Payment payment) async {
    // Wallet crediting is now handled centrally in PaymentRepository._pollPaymentStatus
    // This method is kept for potential UI updates or notifications
    debugPrint('Payment ${payment.id} completed - wallets will be credited by centralized method');
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final passengers =
          await _tripRepository.getTripPassengers(widget.trip.id);
      final tripPairs = await _tripPairRepository.getTripPairs(widget.trip.id);

      // Load payments for each trip pair
      final Map<int, Payment?> pairPayments = {};
      for (final pair in tripPairs) {
        if (pair.passengerId != null) {
          final payment = await _paymentRepository.getPaymentForTripPair(
            tripId: widget.trip.id,
            passengerId: pair.passengerId!,
          );
          pairPayments[pair.id] = payment;
        }
      }

      if (mounted) {
        setState(() {
          _passengers = passengers;
          _tripPairs =
              tripPairs.where((pair) => pair.pairStatus == 'paired').toList();
          _pairPayments = pairPayments;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Error loading data: $e"),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _handleTripAction() async {
    if (_isLoading) return;

    setState(() => _isLoading = true);
    try {
      if (_isActive) {
        debugPrint('Ending trip...'); // Debug log
        final updatedTrip = await _tripRepository.endTrip(widget.trip.id);
        debugPrint('Trip ended: ${updatedTrip.toJson()}'); // Debug log

        if (mounted) {
          setState(() {
            _isActive = false;
            widget.trip = updatedTrip;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                "Trip ended successfully! Duration: ${updatedTrip.durationMinutes ?? 0} minutes",
              ),
              backgroundColor: Colors.green,
            ),
          );
        }

        // Process payments for all trip pairs in the background
        // This will automatically send payment prompts for mobile money
        _processTripPayments(updatedTrip).then((_) {
          // Reload data to update payment statuses
          if (mounted) {
            _loadData();
          }
        });
      } else {
        debugPrint('Starting trip...'); // Debug log
        await _tripRepository.startTrip(widget.trip.id);
        debugPrint('Trip started'); // Debug log

        if (mounted) {
          setState(() {
            _isActive = true;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("Trip started successfully!"),
              backgroundColor: Colors.green,
            ),
          );
        }
      }
    } catch (e) {
      debugPrint('Error in _handleTripAction: $e'); // Debug log
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Error: $e"),
            backgroundColor: Colors.red,
          ),
        );
        setState(() {
          _isActive = !_isActive; // Reset the state on error
        });
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  /// Process payments for all trip pairs after trip completion
  Future<void> _processTripPayments(Trip trip) async {
    if (!mounted) return;

    // Get service fee config from provider once at the start
    final walletProvider = Provider.of<WalletProvider>(context, listen: false);
    final serviceFeeConfig = walletProvider.serviceFeeConfig;

    try {
      // Reload trip pairs to get latest data
      final tripPairs = await _tripPairRepository.getTripPairs(trip.id);
      final pairedPairs = tripPairs.where((pair) => pair.pairStatus == 'paired').toList();

      // Get driver wallet directly using trip.driverId (which is the driver ID, not user ID)
      final driverWallet = await _walletRepository.getWalletByDriverId(trip.driverId);
      if (driverWallet == null) {
        debugPrint('Driver wallet not found for driver ${trip.driverId}');
        return;
      }

      // Process payments for each passenger
      for (final pair in pairedPairs) {
        try {
          if (pair.passengerId == null) continue;

          final paymentMethod = pair.paymentMethod.toLowerCase();
          final tripAmount = trip.amount;

          if (paymentMethod == 'wallet') {
            // For wallet payments, create a payment record with status "completed"
            // Then process through centralized method
            try {
              // Check if payment record already exists
              final existingPayment = await _paymentRepository.getPaymentForTripPair(
                tripId: trip.id,
                passengerId: pair.passengerId!,
              );

              Payment payment;
              if (existingPayment == null) {
                // Create payment record with pending status for wallet payments
                // Note: We use a dummy phone number since wallet payments don't need it
                payment = await _paymentRepository.createPayment(
                  tripId: trip.id,
                  passengerId: pair.passengerId!,
                  phoneNumber: '0000000000', // Dummy for wallet payments
                  amount: tripAmount.toInt(),
                );
              } else {
                payment = existingPayment;
              }

              // Process through centralized method - CREDIT WALLETS FIRST
              // Only mark payment as completed after wallets are successfully credited
              if (payment.status != 'completed') {
                try {
                  await _walletService.processCompletedTripPayment(
                    payment: payment,
                    tripId: trip.id,
                    driverId: trip.driverId,
                    passengerId: pair.passengerId,
                    paymentMethod: 'wallet',
                    serviceFeeConfig: serviceFeeConfig,
                  );
                  
                  // Only mark as completed after successful wallet crediting
                  await _paymentRepository.updatePaymentStatus(payment.id, 'completed');
                  debugPrint('Wallet payment processed via centralized method for passenger ${pair.passengerId}');
                } catch (e) {
                  debugPrint('ERROR: Failed to credit wallets for wallet payment ${payment.id}: $e');
                  // Payment remains in pending status until wallet crediting succeeds
                  // This allows for retry later
                  rethrow;
                }
              } else {
                debugPrint('Payment ${payment.id} already completed. Skipping wallet crediting.');
              }
            } catch (e) {
              debugPrint('Error processing wallet payment for pair ${pair.id}: $e');
              // Continue with other pairs even if one fails
            }
          } else if (paymentMethod == 'airtel_money' || paymentMethod == 'mtn_momo') {
            // Check if payment already exists to avoid duplicates
            final existingPayment = await _paymentRepository.getPaymentForTripPair(
              tripId: trip.id,
              passengerId: pair.passengerId!,
            );

            // Only send if payment doesn't exist or if it failed
            if (existingPayment == null || 
                existingPayment.status == 'failed' || 
                existingPayment.status == 'expired') {
              // Automatically send payment prompt for mobile money
              try {
                await _sendPaymentPromptAutomatic(pair);
                debugPrint('Payment prompt sent automatically for passenger ${pair.passengerId}');
              } catch (e) {
                debugPrint('Error sending payment prompt automatically for pair ${pair.id}: $e');
                // Don't throw - allow the button to be shown for manual retry
              }
            } else {
              debugPrint('Payment prompt already exists for passenger ${pair.passengerId} with status: ${existingPayment.status}');
            }
          }
        } catch (e) {
          debugPrint('Error processing payment for pair ${pair.id}: $e');
          // Continue with other pairs even if one fails
        }
      }
    } catch (e) {
      debugPrint('Error processing trip payments: $e');
    }
  }

  /// Send payment prompt automatically (without UI feedback)
  Future<void> _sendPaymentPromptAutomatic(TripPair pair) async {
    try {
      // Get the passenger's phone number
      final phoneNumber = pair.passenger?.user?.phoneNumber ?? '';
      if (phoneNumber.isEmpty) {
        throw Exception('Phone number not available');
      }

      // Format the phone number to remove country code if present
      String formattedPhoneNumber = phoneNumber;
      if (phoneNumber.startsWith('+256')) {
        formattedPhoneNumber = phoneNumber.substring(4); // Remove +256
      } else if (phoneNumber.startsWith('256')) {
        formattedPhoneNumber = phoneNumber.substring(3); // Remove 256
      }

      // Create payment record and send payment prompt using the repository
      final payment = await _paymentRepository.createPayment(
        tripId: widget.trip.id,
        passengerId: pair.passengerId!,
        phoneNumber: formattedPhoneNumber,
        amount: widget.trip.amount.toInt(),
        onPaymentCompleted: (paymentId, tripId, amount) async {
          // Wallet crediting is now handled centrally in PaymentRepository
          // Just update UI when payment is completed
          if (mounted) {
            final updatedPayment = await _paymentRepository.getPaymentForTripPair(
              tripId: widget.trip.id,
              passengerId: pair.passengerId!,
            );
            if (updatedPayment != null && mounted) {
              setState(() {
                _pairPayments[pair.id] = updatedPayment;
              });
            }
          }
        },
      );

      // Update the payment tracking
      if (mounted) {
        setState(() {
          _pairPayments[pair.id] = payment;
        });
      }

      debugPrint('Payment prompt sent successfully for pair ${pair.id}');
      
      // Restart polling to check for status updates
      _startPaymentStatusPolling();
    } catch (e) {
      debugPrint('Error sending payment prompt automatically: $e');
      // Re-throw to allow caller to handle
      throw e;
    }
  }

  /// Send payment prompt manually (with UI feedback)
  Future<void> _sendPaymentPrompt(TripPair pair) async {
    // Display loading indicator
    setState(() => _isLoading = true);

    try {
      // Get the passenger's phone number
      final phoneNumber = pair.passenger?.user?.phoneNumber ?? '';
      if (phoneNumber.isEmpty) {
        throw Exception('Phone number not available');
      }

      // Format the phone number to remove country code if present
      String formattedPhoneNumber = phoneNumber;
      if (phoneNumber.startsWith('+256')) {
        formattedPhoneNumber = phoneNumber.substring(4); // Remove +256
      } else if (phoneNumber.startsWith('256')) {
        formattedPhoneNumber = phoneNumber.substring(3); // Remove 256
      }

      // Display the payment processing message
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Processing payment request...'),
            backgroundColor: Colors.blue,
            duration: Duration(seconds: 2),
          ),
        );
      }

      // Create payment record and send payment prompt using the repository
      final payment = await _paymentRepository.createPayment(
        tripId: widget.trip.id,
        passengerId: pair.passengerId!,
        phoneNumber: formattedPhoneNumber,
        amount: widget.trip.amount.toInt(),
        onPaymentCompleted: (paymentId, tripId, amount) async {
          // Wallet crediting is now handled centrally in PaymentRepository
          // Just update UI when payment is completed
          if (mounted) {
            final updatedPayment = await _paymentRepository.getPaymentForTripPair(
              tripId: widget.trip.id,
              passengerId: pair.passengerId!,
            );
            if (updatedPayment != null && mounted) {
              setState(() {
                _pairPayments[pair.id] = updatedPayment;
              });
            }
          }
        },
      );

      // Update the payment tracking
      if (mounted) {
        setState(() {
          _pairPayments[pair.id] = payment;
          _isLoading = false;
        });
      }

      // Restart polling to check for status updates
      _startPaymentStatusPolling();

      // Show payment status dialog
      if (mounted) {
        await _showPaymentStatusDialog(payment);
      }
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error sending payment prompt: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _showPaymentStatusDialog(Payment payment) async {
    bool isPolling = true;
    Timer? pollingTimer;

    // Show dialog with loading state
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        return StatefulBuilder(
          builder: (context, setState) {
            // Start polling for payment status
            pollingTimer ??=
                Timer.periodic(const Duration(seconds: 5), (timer) async {
              try {
                final updatedPayment =
                    await _paymentRepository.checkPaymentStatus(payment.id);

                setState(() {
                  payment = updatedPayment;
                });

                // If payment is successful or failed, stop polling
                if (payment.status == 'completed' ||
                    payment.status == 'failed') {
                  isPolling = false;
                  timer.cancel();

                  // If successful, close dialog after 2 seconds and pop screen
                  if (payment.status == 'completed') {
                    Future.delayed(const Duration(seconds: 2), () {
                      if (context.mounted) {
                        Navigator.of(dialogContext).pop();
                        Navigator.of(context)
                            .pop(); // Pop the start trip screen
                      }
                    });
                  }
                }
              } catch (e) {
                debugPrint('Error checking payment status: $e');
              }
            });

            return AlertDialog(
              title: const Text('Payment Status'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (isPolling)
                    Column(
                      children: [
                        const CircularProgressIndicator(),
                        const SizedBox(height: 16),
                        Text(
                          'Waiting for payment confirmation...',
                          style: TextStyle(color: Colors.grey[700]),
                        ),
                      ],
                    )
                  else if (payment.status == 'completed')
                    const Column(
                      children: [
                        Icon(
                          Icons.check_circle,
                          color: Colors.green,
                          size: 48,
                        ),
                        SizedBox(height: 16),
                        Text(
                          'Payment Successful!',
                          style: TextStyle(
                            color: Colors.green,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    )
                  else
                    const Column(
                      children: [
                        Icon(
                          Icons.error,
                          color: Colors.red,
                          size: 48,
                        ),
                        SizedBox(height: 16),
                        Text(
                          'Payment Failed',
                          style: TextStyle(
                            color: Colors.red,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  const SizedBox(height: 16),
                  Text('Amount: ${payment.amount} UGX'),
                  Text('Phone: ${payment.phoneNumber}'),
                ],
              ),
              actions: [
                if (!isPolling)
                  TextButton(
                    onPressed: () {
                      Navigator.of(dialogContext).pop();
                    },
                    child: const Text('Close'),
                  ),
              ],
            );
          },
        );
      },
    ).then((_) {
      // Make sure to cancel the timer when the dialog is closed
      pollingTimer?.cancel();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.trip.tripStatus == 'completed'
              ? "Completed Trip"
              : _isActive
                  ? "Active Trip"
                  : "Start Trip",
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Trip Details Card
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "UGX ${NumberFormat("#,###").format(widget.trip.amount)}",
                              style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                const Icon(Icons.circle_outlined, size: 16),
                                const SizedBox(width: 8),
                                Expanded(child: Text(widget.trip.origin)),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                const Icon(Icons.location_on, size: 16),
                                const SizedBox(width: 8),
                                Expanded(child: Text(widget.trip.destination)),
                              ],
                            ),
                            const SizedBox(height: 16),
                            Text(
                              "Date: ${DateFormat('MMM dd, yyyy').format(widget.trip.departure)}",
                              style: const TextStyle(fontSize: 16),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              "Start Time: ${widget.trip.startTime}",
                              style: const TextStyle(fontSize: 16),
                            ),
                            if (widget.trip.driver?.user != null) ...[
                              const SizedBox(height: 16),
                              const Divider(),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  CircleAvatar(
                                    backgroundColor:
                                        Theme.of(context).primaryColor,
                                    child: Text(
                                      widget.trip.driver!.user!.firstName[0],
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          "${widget.trip.driver!.user!.firstName} ${widget.trip.driver!.user!.lastName}",
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 16,
                                          ),
                                        ),
                                        Text(
                                          widget.trip.driver!.user!.phoneNumber,
                                          style: TextStyle(
                                            color: Colors.grey[600],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Passengers List
                    const Text(
                      "Passengers",
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (_passengers.isEmpty)
                      const Center(
                        child: Text(
                          "No passengers booked for this trip",
                          style: TextStyle(
                            color: Colors.grey,
                            fontSize: 16,
                          ),
                        ),
                      )
                    else
                      ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: _passengers.length,
                        itemBuilder: (context, index) {
                          final passenger = _passengers[index];
                          // Find the corresponding TripPair for this passenger
                          final tripPair = _tripPairs.firstWhere(
                            (pair) => pair.passengerId == passenger.passengerId,
                            orElse: () => TripPair(
                              id: 0,
                              tripId: 0,
                              driverId: 0,
                              passengerId: 0,
                              pairStatus: '',
                              paymentMethod: '',
                              paymentStatus: 'pending',
                              actionAt: DateTime.now(),
                            ),
                          );

                          return _buildPassengerCard(tripPair);
                        },
                      ),
                  ],
                ),
              ),
            ),
            // Slider Button - Only show if trip is not completed
            if (widget.trip.tripStatus != 'completed')
              Padding(
                padding: const EdgeInsets.all(16),
                child: SliderButton(
                  text: _isActive ? "Slide to End Trip" : "Slide to Start Trip",
                  onComplete: _handleTripAction,
                  isLoading: _isLoading,
                  isActive: _isActive,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildPassengerCard(TripPair pair) {
    final passenger = pair.passenger;
    if (passenger == null) return const SizedBox.shrink();

    final user = passenger.user;
    if (user == null) return const SizedBox.shrink();

    // Check if payment exists and its status
    final payment = _pairPayments[pair.id];
    final hasPayment = payment != null;
    final paymentCompleted = hasPayment && payment.status == 'completed';
    final paymentFailed = hasPayment && (payment.status == 'failed' || payment.status == 'expired');
    
    // Only show button if:
    // 1. Trip is completed
    // 2. Payment doesn't exist OR payment failed
    // 3. Payment is not completed
    final canSendPrompt = widget.trip.tripStatus == 'completed' &&
        !paymentCompleted &&
        (!hasPayment || paymentFailed);

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8.0),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: Theme.of(context).primaryColor,
                  child: Text(
                    user.name.isNotEmpty ? user.name[0].toUpperCase() : '?',
                    style: const TextStyle(color: Colors.white),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user.name,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      Text(user.phoneNumber),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Text(
                  'Payment Method: ',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.grey[700],
                  ),
                ),
                Chip(
                  label: Text(
                    pair.paymentMethod == 'airtel_money'
                        ? 'Airtel Money'
                        : pair.paymentMethod == 'mtn_momo'
                            ? 'MTN MoMo'
                            : pair.paymentMethod,
                  ),
                  backgroundColor: pair.paymentMethod == 'airtel_money'
                      ? Colors.red[100]
                      : pair.paymentMethod == 'mtn_momo'
                          ? Colors.yellow[100]
                          : Colors.grey[200],
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (pair.paymentMethod == 'airtel_money' ||
                pair.paymentMethod == 'mtn_momo')
              Builder(
                builder: (context) {
                  final payment = _pairPayments[pair.id];
                  final hasPayment = payment != null;
                  final paymentCompleted = hasPayment && payment.status == 'completed';
                  final paymentPending = hasPayment && payment.status == 'pending';
                  final paymentFailed = hasPayment && (payment.status == 'failed' || payment.status == 'expired');

                  // Show payment status or button
                  if (paymentCompleted) {
                    return Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.green[50],
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.green[300]!),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.check_circle, color: Colors.green[700], size: 20),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Payment completed successfully',
                              style: TextStyle(
                                color: Colors.green[700],
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  } else if (paymentFailed) {
                    return Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.red[50],
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.red[300]!),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.error, color: Colors.red[700], size: 20),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Payment ${payment?.status == 'expired' ? 'expired' : 'failed'}',
                              style: TextStyle(
                                color: Colors.red[700],
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  } else if (paymentPending) {
                    return Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.blue[50],
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.blue[300]!),
                      ),
                      child: Row(
                        children: [
                          const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Payment prompt sent, waiting for confirmation...',
                              style: TextStyle(
                                color: Colors.blue[700],
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  } else if (canSendPrompt) {
                    // Show button only if payment doesn't exist or failed
                    return Container(
                      width: double.infinity,
                      padding: const EdgeInsets.only(top: 8),
                      child: ElevatedButton.icon(
                        onPressed: () => _sendPaymentPrompt(pair),
                        icon: Icon(
                          pair.paymentMethod == 'airtel_money'
                              ? Icons.monetization_on
                              : Icons.money,
                          color: Colors.white,
                        ),
                        label: Text(
                          paymentFailed ? 'Retry Payment Prompt' : 'Send Payment Prompt',
                          style: const TextStyle(color: Colors.white),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: pair.paymentMethod == 'airtel_money'
                              ? Colors.red
                              : Colors.yellow[700],
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    );
                  } else {
                    return Container(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        widget.trip.tripStatus != 'completed'
                            ? 'Trip must be completed before sending payment prompt'
                            : 'Payment prompt will be sent automatically',
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    );
                  }
                },
              )
            else
              Container(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  widget.trip.tripStatus != 'completed'
                      ? 'Trip must be completed before sending payment prompt'
                      : widget.trip.paymentStatus != 'pending'
                          ? 'Payment already processed'
                          : 'No mobile money payment method available',
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
