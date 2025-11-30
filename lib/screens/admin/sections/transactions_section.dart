import 'package:flutter/material.dart';
import 'package:gomate/models/models.dart';
import 'package:gomate/repositories/payment_repository.dart';
import 'package:gomate/repositories/trip_repository.dart';
import 'package:intl/intl.dart';

class TransactionsSection extends StatefulWidget {
  const TransactionsSection({super.key});

  @override
  State<TransactionsSection> createState() => _TransactionsSectionState();
}

class _TransactionsSectionState extends State<TransactionsSection> {
  final PaymentRepository _paymentRepository = PaymentRepository();
  final TripRepository _tripRepository = TripRepository();

  List<Payment> _transactions = [];
  bool _isLoading = false;
  String _errorMessage = '';

  @override
  void initState() {
    super.initState();
    _loadTransactions();
  }

  Future<void> _loadTransactions() async {
    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    try {
      final transactions = await _paymentRepository.getAllPayments();
      setState(() {
        _transactions = transactions;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Failed to load transactions: $e';
        _isLoading = false;
      });
    }
  }

  Future<void> _deleteTransaction(int id) async {
    try {
      await _paymentRepository.deletePayment(id);
      _loadTransactions();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Transaction deleted successfully'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to delete transaction: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _updateTransactionStatus(int id, String status) async {
    try {
      await _paymentRepository.updatePaymentStatus(id, status);
      _loadTransactions();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Transaction status updated to $status'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to update transaction status: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Payment Transactions'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadTransactions,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage.isNotEmpty
              ? Center(
                  child: Text(_errorMessage,
                      style: const TextStyle(color: Colors.red)))
              : _transactions.isEmpty
                  ? const Center(child: Text('No transactions found'))
                  : _buildTransactionsTable(),
    );
  }

  Widget _buildTransactionsTable() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Card(
        elevation: 4,
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Payment Transactions',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Manage all payment transactions in the system',
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.blue[50],
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      '${_transactions.length} transactions',
                      style: TextStyle(
                        color: Colors.blue[700],
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Divider(),
              const SizedBox(height: 8),
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: SingleChildScrollView(
                    child: DataTable(
                      columnSpacing: 16,
                      horizontalMargin: 16,
                      headingRowHeight: 48,
                      dataRowMinHeight: 64,
                      dataRowMaxHeight: 120,
                      showCheckboxColumn: false,
                      columns: const [
                        DataColumn(
                          label: Text('Trip',
                              style: TextStyle(fontWeight: FontWeight.bold)),
                          tooltip: 'Trip origin and destination',
                        ),
                        DataColumn(
                          label: Text('Passenger',
                              style: TextStyle(fontWeight: FontWeight.bold)),
                          tooltip: 'Passenger name',
                        ),
                        DataColumn(
                          label: Text('Driver',
                              style: TextStyle(fontWeight: FontWeight.bold)),
                          tooltip: 'Driver name',
                        ),
                        DataColumn(
                          label: Text('Amount',
                              style: TextStyle(fontWeight: FontWeight.bold)),
                          numeric: true,
                          tooltip: 'Payment amount',
                        ),
                        DataColumn(
                          label: Text('Status',
                              style: TextStyle(fontWeight: FontWeight.bold)),
                          tooltip: 'Payment status',
                        ),
                        DataColumn(
                          label: Text('Date',
                              style: TextStyle(fontWeight: FontWeight.bold)),
                          tooltip: 'Date of transaction',
                        ),
                        DataColumn(
                          label: Text('Actions',
                              style: TextStyle(fontWeight: FontWeight.bold)),
                          tooltip: 'Available actions',
                        ),
                      ],
                      rows: _transactions.map((transaction) {
                        return DataRow(
                          cells: [
                            DataCell(
                              transaction.tripId == null
                                  ? const Text('Wallet Top-up')
                                  : FutureBuilder<Trip>(
                                      future: _tripRepository
                                          .getTripById(transaction.tripId!),
                                      builder: (context, snapshot) {
                                        if (snapshot.connectionState ==
                                            ConnectionState.waiting) {
                                          return const Center(
                                              child: CircularProgressIndicator(
                                                  strokeWidth: 2));
                                        }
                                        if (snapshot.hasError) {
                                          return Text('Error: ${snapshot.error}',
                                              style:
                                                  const TextStyle(color: Colors.red));
                                        }
                                        if (!snapshot.hasData) {
                                          return const Text('Unknown trip');
                                        }
                                        return Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: [
                                            RichText(
                                              text: TextSpan(
                                                style: DefaultTextStyle.of(context)
                                                    .style,
                                                children: [
                                                  const TextSpan(
                                                    text: 'From: ',
                                                    style: TextStyle(
                                                      fontWeight: FontWeight.bold,
                                                      color: Colors.blue,
                                                    ),
                                                  ),
                                                  TextSpan(
                                                    text: snapshot.data!.origin,
                                                  ),
                                                ],
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            RichText(
                                              text: TextSpan(
                                                style: DefaultTextStyle.of(context)
                                                    .style,
                                                children: [
                                                  const TextSpan(
                                                    text: 'To: ',
                                                    style: TextStyle(
                                                      fontWeight: FontWeight.bold,
                                                      color: Colors.red,
                                                    ),
                                                  ),
                                                  TextSpan(
                                                    text: snapshot.data!.destination,
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        );
                                      },
                                    ),
                            ),
                            DataCell(
                              transaction.passengerId == null
                                  ? const Text('Wallet Top-up')
                                  : FutureBuilder<Passenger>(
                                      future:
                                          _paymentRepository.getPassengerForPayment(
                                              transaction.passengerId!),
                                      builder: (context, snapshot) {
                                        if (snapshot.connectionState ==
                                            ConnectionState.waiting) {
                                          return const Center(
                                              child: CircularProgressIndicator(
                                                  strokeWidth: 2));
                                        }
                                        if (snapshot.hasError || !snapshot.hasData) {
                                          return const Text('Unknown passenger');
                                        }
                                        return Tooltip(
                                          message: snapshot.data!.user?.name ?? 'Unknown',
                                          child: Text(
                                            snapshot.data!.user?.name ?? 'Unknown',
                                            softWrap: true,
                                          ),
                                        );
                                      },
                                    ),
                            ),
                            DataCell(
                              transaction.tripId == null
                                  ? const Text('N/A')
                                  : FutureBuilder<Trip>(
                                      future: _tripRepository
                                          .getTripById(transaction.tripId!),
                                      builder: (context, snapshot) {
                                        if (snapshot.connectionState ==
                                            ConnectionState.waiting) {
                                          return const Center(
                                              child: CircularProgressIndicator(
                                                  strokeWidth: 2));
                                        }
                                        if (snapshot.hasError || !snapshot.hasData) {
                                          return const Text('Unknown driver');
                                        }
                                        return Tooltip(
                                          message: snapshot.data!.driver?.user?.name ?? 'Unknown',
                                          child: Text(
                                            snapshot.data!.driver?.user?.name ??
                                                'Unknown',
                                            softWrap: true,
                                          ),
                                        );
                                      },
                                    ),
                            ),
                            DataCell(
                              Container(
                                constraints: const BoxConstraints(maxWidth: 80),
                                child: Text(
                                  '${transaction.amount} ${transaction.currency}',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold),
                                ),
                              ),
                            ),
                            DataCell(
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: transaction.status == 'completed'
                                      ? Colors.green.withOpacity(0.2)
                                      : transaction.status == 'pending'
                                          ? Colors.orange.withOpacity(0.2)
                                          : Colors.red.withOpacity(0.2),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Text(
                                  transaction.status,
                                  style: TextStyle(
                                    color: transaction.status == 'completed'
                                        ? Colors.green
                                        : transaction.status == 'pending'
                                            ? Colors.orange
                                            : Colors.red,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ),
                            DataCell(
                              Container(
                                constraints:
                                    const BoxConstraints(maxWidth: 100),
                                child: Text(
                                  DateFormat('MMM dd, yyyy\nHH:mm')
                                      .format(transaction.createdAt),
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ),
                            ),
                            DataCell(
                              Container(
                                width: 100,
                                padding: const EdgeInsets.all(4),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.more_horiz),
                                      tooltip: 'Actions',
                                      color: Colors.blue,
                                      onPressed: () {
                                        _showActionMenu(context, transaction);
                                      },
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.delete),
                                      tooltip: 'Delete',
                                      color: Colors.red,
                                      onPressed: () {
                                        _showDeleteConfirmationDialog(
                                            transaction.id);
                                      },
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        );
                      }).toList(),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showDeleteConfirmationDialog(int id) async {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Delete Transaction'),
          content: const SingleChildScrollView(
            child: Text(
                'Are you sure you want to delete this transaction? This action cannot be undone.'),
          ),
          actions: <Widget>[
            TextButton(
              child: const Text('Cancel'),
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
            TextButton(
              child: const Text('Delete', style: TextStyle(color: Colors.red)),
              onPressed: () {
                Navigator.of(context).pop();
                _deleteTransaction(id);
              },
            ),
          ],
        );
      },
    );
  }

  Future<void> _showActionMenu(
      BuildContext context, Payment transaction) async {
    final result = await showDialog<String>(
      context: context,
      builder: (BuildContext context) {
        return SimpleDialog(
          title: const Text('Update Payment Status'),
          children: <Widget>[
            SimpleDialogOption(
              onPressed: () {
                Navigator.pop(context, 'pending');
              },
              child: const Row(
                children: [
                  Icon(Icons.pending, color: Colors.orange, size: 24),
                  SizedBox(width: 16),
                  Text('Set as Pending'),
                ],
              ),
            ),
            SimpleDialogOption(
              onPressed: () {
                Navigator.pop(context, 'completed');
              },
              child: const Row(
                children: [
                  Icon(Icons.check_circle, color: Colors.green, size: 24),
                  SizedBox(width: 16),
                  Text('Set as Completed'),
                ],
              ),
            ),
            SimpleDialogOption(
              onPressed: () {
                Navigator.pop(context, 'failed');
              },
              child: const Row(
                children: [
                  Icon(Icons.cancel, color: Colors.red, size: 24),
                  SizedBox(width: 16),
                  Text('Set as Failed'),
                ],
              ),
            ),
          ],
        );
      },
    );

    if (result != null) {
      await _updateTransactionStatus(transaction.id, result);
    }
  }
}
