import 'package:flutter/material.dart';
import 'package:gomate/models/models.dart';
import 'package:gomate/repositories/payment_repository.dart';
import 'package:gomate/repositories/trip_repository.dart';
import 'package:gomate/utils/session.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class TransactionHistoryScreen extends StatefulWidget {
  const TransactionHistoryScreen({super.key});

  @override
  State<TransactionHistoryScreen> createState() =>
      _TransactionHistoryScreenState();
}

class _TransactionHistoryScreenState extends State<TransactionHistoryScreen>
    with SingleTickerProviderStateMixin {
  final PaymentRepository _paymentRepository = PaymentRepository();
  final TripRepository _tripRepository = TripRepository();

  late TabController _tabController;
  bool _isLoading = true;
  bool _hasError = false;
  String _errorMessage = '';

  List<Payment> _driverTransactions = [];
  List<Payment> _passengerTransactions = [];

  bool _isDriver = false;
  bool _isPassenger = false;
  int? _passengerId;
  int? _driverId;

  @override
  void initState() {
    super.initState();
    _loadUserRolesAndTransactions();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadUserRolesAndTransactions() async {
    setState(() {
      _isLoading = true;
      _hasError = false;
    });

    try {
      final sessionProvider =
          Provider.of<SessionProvider>(context, listen: false);
      final user = sessionProvider.currentUser();

      if (user == null) {
        throw Exception('No user is logged in');
      }

      // Check user roles using standardized role getter
      final userRole = user.role;
      final isDriver = userRole == UserRole.driver;
      final isPassenger = userRole == UserRole.passenger;

      // Get role-specific IDs
      int? driverId;
      int? passengerId;

      if (isDriver && user.driver != null) {
        driverId = user.driver!.id;
      }

      if (isPassenger && user.passenger != null) {
        passengerId = user.passenger!.id;
      }

      // Initialize tab controller based on user roles
      // Note: With standardized role logic, a user can only be one role at a time
      // (driver takes priority), so we only show one tab
      _tabController = TabController(
        length: 1,
        vsync: this,
      );

      // Set state with user role information
      setState(() {
        _isDriver = isDriver;
        _isPassenger = isPassenger;
        _driverId = driverId;
        _passengerId = passengerId;
      });

      // Load transactions
      await _loadTransactions();
    } catch (e) {
      setState(() {
        _hasError = true;
        _errorMessage = e.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _loadTransactions() async {
    try {
      // Load all payments
      final allPayments = await _paymentRepository.getAllPayments();

      // Split into driver and passenger transactions
      List<Payment> driverTransactions = [];
      List<Payment> passengerTransactions = [];

      // Process passenger transactions
      if (_isPassenger && _passengerId != null) {
        passengerTransactions = allPayments
            .where((payment) => payment.passengerId == _passengerId)
            .toList();
      }

      // Process driver transactions (need to find trips by driver)
      if (_isDriver && _driverId != null) {
        // Get all trips by this driver
        final driverTrips = await _tripRepository.getDriverTrips(_driverId!);
        final driverTripIds = driverTrips.map((trip) => trip.id).toSet();

        // Filter payments for trips by this driver
        driverTransactions = allPayments
            .where((payment) => driverTripIds.contains(payment.tripId))
            .toList();
      }

      setState(() {
        _driverTransactions = driverTransactions;
        _passengerTransactions = passengerTransactions;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _hasError = true;
        _errorMessage = e.toString();
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Transaction History'),
        bottom: (_isDriver && _isPassenger && !_isLoading && !_hasError)
            ? TabBar(
                controller: _tabController,
                tabs: const [
                  Tab(text: 'As Passenger'),
                  Tab(text: 'As Driver'),
                ],
              )
            : null,
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_hasError) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.error_outline,
                size: 64,
                color: Colors.red,
              ),
              const SizedBox(height: 16),
              Text(
                'Error loading transactions',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              Text(
                _errorMessage,
                style: Theme.of(context).textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: _loadUserRolesAndTransactions,
                icon: const Icon(Icons.refresh),
                label: const Text('Try Again'),
              ),
            ],
          ),
        ),
      );
    }

    // Handle the case where user is both driver and passenger
    if (_isDriver && _isPassenger) {
      return TabBarView(
        controller: _tabController,
        children: [
          _buildTransactionList(_passengerTransactions, isDriverView: false),
          _buildTransactionList(_driverTransactions, isDriverView: true),
        ],
      );
    }

    // Handle the case where user is only driver or only passenger
    if (_isDriver) {
      return _buildTransactionList(_driverTransactions, isDriverView: true);
    }

    if (_isPassenger) {
      return _buildTransactionList(_passengerTransactions, isDriverView: false);
    }

    // Fallback for users without any role
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.account_balance_wallet_outlined,
            size: 64,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 24),
          Text(
            'No Transaction History',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Text(
              'You need to be registered as a passenger or driver to see transaction history.',
              style: Theme.of(context).textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTransactionList(List<Payment> transactions,
      {required bool isDriverView}) {
    if (transactions.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.receipt_long_outlined,
              size: 64,
              color: Colors.grey[400],
            ),
            const SizedBox(height: 24),
            Text(
              isDriverView
                  ? 'No Driver Transactions'
                  : 'No Passenger Transactions',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Text(
                isDriverView
                    ? 'You have not received any payments for your trips yet.'
                    : 'You have not made any payments for trips yet.',
                style: Theme.of(context).textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      );
    }

    // Sort transactions by date (newest first)
    final sortedTransactions = List<Payment>.from(transactions)
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    return RefreshIndicator(
      onRefresh: _loadTransactions,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: sortedTransactions.length,
        separatorBuilder: (context, index) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final transaction = sortedTransactions[index];
          return _buildTransactionCard(transaction, isDriverView);
        },
      ),
    );
  }

  Widget _buildTransactionCard(Payment payment, bool isDriverView) {
    // Get status color
    Color statusColor;
    IconData statusIcon;

    switch (payment.status.toLowerCase()) {
      case 'completed':
        statusColor = Colors.green;
        statusIcon = Icons.check_circle;
        break;
      case 'pending':
        statusColor = Colors.orange;
        statusIcon = Icons.pending;
        break;
      case 'failed':
        statusColor = Colors.red;
        statusIcon = Icons.error;
        break;
      case 'expired':
        statusColor = Colors.grey;
        statusIcon = Icons.timer_off;
        break;
      default:
        statusColor = Colors.blue;
        statusIcon = Icons.info;
    }

    // Format the amount
    final formattedAmount = NumberFormat.currency(
      symbol: payment.currency,
      decimalDigits: 0,
    ).format(payment.amount);

    // Format the date
    final formattedDate =
        DateFormat('MMM dd, yyyy · h:mm a').format(payment.createdAt);

    return FutureBuilder<Trip?>(
      future: payment.tripId != null
          ? _tripRepository.getTripById(payment.tripId!)
          : Future.value(null),
      builder: (context, snapshot) {
        final trip = snapshot.data;
        final loading = snapshot.connectionState == ConnectionState.waiting;

        return Card(
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          child: Container(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header with amount and status
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Amount with transaction type
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            formattedAmount,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                            softWrap: true,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            isDriverView ? 'Payment Received' : 'Payment Sent',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey[600],
                            ),
                            softWrap: true,
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(width: 8),

                    // Status badge
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: statusColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: statusColor.withOpacity(0.5),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              statusIcon,
                              size: 14,
                              color: statusColor,
                            ),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                payment.status.toUpperCase(),
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: statusColor,
                                ),
                                softWrap: true,
                                overflow: TextOverflow.visible,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // Trip details
                if (loading)
                  const Center(
                    child: SizedBox(
                      height: 40,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                else if (trip != null)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Trip route
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Padding(
                            padding: EdgeInsets.only(top: 2),
                            child: Icon(
                              Icons.circle_outlined,
                              size: 16,
                              color: Colors.grey,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'From',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey[600],
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  trip.origin,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                  ),
                                  softWrap: true,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Padding(
                            padding: EdgeInsets.only(top: 2),
                            child: Icon(
                              Icons.location_on,
                              size: 16,
                              color: Colors.grey,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'To',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey[600],
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  trip.destination,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                  ),
                                  softWrap: true,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  )
                else
                  const Text(
                    'Trip details not available',
                    style: TextStyle(
                      fontSize: 14,
                      fontStyle: FontStyle.italic,
                      color: Colors.grey,
                    ),
                  ),

                const SizedBox(height: 12),

                // Payment details
                Wrap(
                  spacing: 16,
                  runSpacing: 8,
                  children: [
                    // Date
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.calendar_today,
                          size: 14,
                          color: Colors.grey,
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            formattedDate,
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey[600],
                            ),
                            softWrap: true,
                          ),
                        ),
                      ],
                    ),

                    // Payment method
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.phone_android,
                          size: 14,
                          color: Colors.grey,
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            payment.phoneNumber,
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey[600],
                            ),
                            softWrap: true,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
