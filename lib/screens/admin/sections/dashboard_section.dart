import "package:flutter/material.dart";
import "package:gomate/config/supabase_client.dart";
import "package:intl/intl.dart";

class DashboardSection extends StatefulWidget {
  const DashboardSection({super.key});

  @override
  State<DashboardSection> createState() => _DashboardSectionState();
}

class _DashboardSectionState extends State<DashboardSection> {
  bool _isLoading = true;
  Map<String, int> _stats = {};
  List<_ChartData> _tripTrend = [];
  List<_ChartData> _transactionTrend = [];
  Map<String, double> _paymentMethodsData = {};

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
    });

    try {
      await Future.wait([
        _loadStats(),
        _loadTripTrend(),
        _loadTransactionTrend(),
        _loadPaymentMethods(),
      ]);

      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Error loading dashboard data: ${error.toString()}"),
          backgroundColor: Colors.red,
        ),
      );
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _loadStats() async {
    try {
      final users = await supabase
          .from("user")
          .select("id")
          .eq("is_admin", false)
          .count();
      final trips = await supabase.from("trip").select("id").count();
      final drivers = await supabase.from("driver").select("id").count();
      final passengers = await supabase.from("passenger").select("id").count();
      final vehicles =
          await supabase.from("driver_vehicle").select("id").count();
      final pairRequests =
          await supabase.from("trip_pair").select("id").count();
      final transactions = await supabase.from("payment").select("id").count();

      if (!mounted) return;

      setState(() {
        _stats = {
          "Users": users.count,
          "Trips": trips.count,
          "Drivers": drivers.count,
          "Passengers": passengers.count,
          "Vehicles": vehicles.count,
          "Pair Requests": pairRequests.count,
          "Transactions": transactions.count,
        };
      });
    } catch (error) {
      debugPrint("Error loading stats: $error");
      rethrow;
    }
  }

  Future<void> _loadTripTrend() async {
    try {
      // Get trips created in the last 7 days grouped by day
      final DateTime now = DateTime.now();
      final DateTime sevenDaysAgo = now.subtract(const Duration(days: 7));

      final response = await supabase
          .from("trip")
          .select("created_at")
          .gte("created_at", sevenDaysAgo.toIso8601String());

      // Group by day
      Map<String, int> tripsByDay = {};
      for (int i = 0; i < 7; i++) {
        final day = now.subtract(Duration(days: i));
        final dayKey = DateFormat('MM-dd').format(day);
        tripsByDay[dayKey] = 0;
      }

      for (final trip in response) {
        final tripDate = DateTime.parse(trip['created_at']);
        final dayKey = DateFormat('MM-dd').format(tripDate);
        if (tripsByDay.containsKey(dayKey)) {
          tripsByDay[dayKey] = (tripsByDay[dayKey] ?? 0) + 1;
        }
      }

      // Convert to chart data format
      List<_ChartData> chartData = [];
      final sortedDays = tripsByDay.keys.toList()..sort();
      for (int i = 0; i < sortedDays.length; i++) {
        final day = sortedDays[i];
        chartData.add(_ChartData(day, tripsByDay[day]!.toDouble()));
      }

      if (mounted) {
        setState(() {
          _tripTrend = chartData;
        });
      }
    } catch (error) {
      debugPrint("Error loading trip trend: $error");
      rethrow;
    }
  }

  Future<void> _loadTransactionTrend() async {
    try {
      // Get transactions from the last 7 days
      final DateTime now = DateTime.now();
      final DateTime sevenDaysAgo = now.subtract(const Duration(days: 7));

      final response = await supabase
          .from("payment")
          .select("created_at, amount, status")
          .gte("created_at", sevenDaysAgo.toIso8601String());

      // Debug: Log the raw response to see what data we're working with
      debugPrint("Transaction data fetched: ${response.length} records");
      for (final item in response) {
        debugPrint(
            "Transaction: date=${item['created_at']}, amount=${item['amount']}, type=${item['amount'].runtimeType}, status=${item['status']}");
      }

      // Group by day
      Map<String, double> transactionsByDay = {};
      for (int i = 0; i < 7; i++) {
        final day = now.subtract(Duration(days: i));
        final dayKey = DateFormat('MM-dd').format(day);
        transactionsByDay[dayKey] = 0;
      }

      for (final transaction in response) {
        // Only count completed transactions
        if (transaction['status'] != 'completed') continue;

        final transactionDate = DateTime.parse(transaction['created_at']);
        final dayKey = DateFormat('MM-dd').format(transactionDate);
        if (transactionsByDay.containsKey(dayKey)) {
          // Handle different types of amount values
          double transactionAmount = 0.0;
          final rawAmount = transaction['amount'];

          if (rawAmount is int) {
            transactionAmount = rawAmount.toDouble();
          } else if (rawAmount is double) {
            transactionAmount = rawAmount;
          } else if (rawAmount is String) {
            transactionAmount = double.tryParse(rawAmount) ?? 0.0;
          }

          // Normalize amount - if very large, assume it's in smallest currency unit
          if (transactionAmount > 10000) {
            transactionAmount =
                transactionAmount / 100; // Convert from cents to dollars
          }

          final currentAmount = transactionsByDay[dayKey] ?? 0;
          final newAmount = currentAmount + transactionAmount;
          debugPrint(
              "Adding to $dayKey: $currentAmount + $transactionAmount = $newAmount");
          transactionsByDay[dayKey] = newAmount;
        }
      }

      // Debug: Log the final calculated values per day
      debugPrint("Final transaction amounts by day:");
      transactionsByDay.forEach((day, amount) {
        debugPrint("$day: $amount");
      });

      // Convert to chart data format
      List<_ChartData> chartData = [];
      final sortedDays = transactionsByDay.keys.toList()..sort();
      for (int i = 0; i < sortedDays.length; i++) {
        final day = sortedDays[i];
        chartData.add(_ChartData(day, transactionsByDay[day]!));
      }

      if (mounted) {
        setState(() {
          _transactionTrend = chartData;
        });
      }
    } catch (error) {
      debugPrint("Error loading transaction trend: $error");
      rethrow;
    }
  }

  Future<void> _loadPaymentMethods() async {
    try {
      // Get all trip pairs with payment methods
      final response = await supabase
          .from("trip_pair")
          .select("payment_method")
          .not("payment_method", "is", null)
          .gt("payment_method", "");

      Map<String, double> paymentMethodsData = {};

      // Count occurrences of each payment method manually
      for (final item in response) {
        final method = item['payment_method'] as String;
        paymentMethodsData[method] = (paymentMethodsData[method] ?? 0) + 1;
      }

      if (mounted) {
        setState(() {
          _paymentMethodsData = paymentMethodsData;
        });
      }
    } catch (error) {
      debugPrint("Error loading payment methods: $error");
      rethrow;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Dashboard"),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadData,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "Statistics Overview",
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 24),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final cardWidth = constraints.maxWidth > 1200
                            ? constraints.maxWidth / 4
                            : constraints.maxWidth > 800
                                ? constraints.maxWidth / 3
                                : constraints.maxWidth > 600
                                    ? constraints.maxWidth / 2
                                    : constraints.maxWidth;
                        return Wrap(
                          spacing: 16,
                          runSpacing: 16,
                          children: _stats.entries.map((entry) {
                            return SizedBox(
                              width: cardWidth - 16,
                              child: _StatCard(
                                title: entry.key,
                                value: entry.value,
                              ),
                            );
                          }).toList(),
                        );
                      },
                    ),
                    const SizedBox(height: 32),

                    // Charts Section
                    const Text(
                      "Analytics",
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 24),

                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: _buildChartCard(
                            "Trips (Last 7 Days)",
                            _buildSimpleTripTrendChart(),
                            Colors.green,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: _buildChartCard(
                            "Transaction Volume (Last 7 Days)",
                            _buildSimpleTransactionTrendChart(),
                            Colors.indigo,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 16),

                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: _buildChartCard(
                            "Payment Methods",
                            _buildSimplePaymentMethodsChart(),
                            Colors.orange,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildChartCard(String title, Widget chart, Color color) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
                Icon(Icons.analytics, color: color),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 250,
              child: chart,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSimpleTripTrendChart() {
    if (_tripTrend.isEmpty) {
      return const Center(child: Text("No trip data available"));
    }

    final double maxValue = _tripTrend
        .map((e) => e.value)
        .reduce((value, element) => value > element ? value : element);

    return Column(
      children: [
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: _tripTrend.map((data) {
              final double height =
                  maxValue > 0 ? (data.value / maxValue) * 200 : 0;

              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text(
                        data.value.toInt().toString(),
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.green,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        height: height,
                        decoration: const BoxDecoration(
                          color: Colors.green,
                          borderRadius:
                              BorderRadius.vertical(top: Radius.circular(4)),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: _tripTrend.map((data) {
            return Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2.0),
                child: Text(
                  data.label,
                  style: const TextStyle(fontSize: 10),
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildSimpleTransactionTrendChart() {
    if (_transactionTrend.isEmpty) {
      return const Center(child: Text("No transaction data available"));
    }

    final double maxValue = _transactionTrend
        .map((e) => e.value)
        .reduce((value, element) => value > element ? value : element);

    return Column(
      children: [
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: _transactionTrend.map((data) {
              final double height =
                  maxValue > 0 ? (data.value / maxValue) * 200 : 0;

              // Format the amount as UGX currency
              String formattedAmount;
              if (data.value == 0) {
                formattedAmount = "0";
              } else if (data.value < 1000) {
                formattedAmount = "${data.value.toStringAsFixed(0)} UGX";
              } else {
                formattedAmount =
                    "${NumberFormat.compact().format(data.value)} UGX";
              }

              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text(
                        formattedAmount,
                        style: const TextStyle(
                          fontSize: 10,
                          color: Colors.indigo,
                          fontWeight: FontWeight.bold,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 4),
                      Container(
                        height: height,
                        decoration: const BoxDecoration(
                          color: Colors.indigo,
                          borderRadius:
                              BorderRadius.vertical(top: Radius.circular(4)),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: _transactionTrend.map((data) {
            return Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2.0),
                child: Text(
                  data.label,
                  style: const TextStyle(fontSize: 10),
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildSimplePaymentMethodsChart() {
    if (_paymentMethodsData.isEmpty) {
      return const Center(child: Text("No payment method data available"));
    }

    final colors = [
      Colors.red.shade400,
      Colors.yellow.shade700,
      Colors.blue.shade400,
      Colors.orange.shade600,
      Colors.purple.shade400,
      Colors.teal.shade400,
      Colors.green.shade400,
    ];

    final total = _paymentMethodsData.values.fold<double>(0, (p, v) => p + v);

    // Sort by value descending
    final List<MapEntry<String, double>> sortedEntries =
        _paymentMethodsData.entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value));

    return Column(
      children: [
        Expanded(
          child: ListView.builder(
            itemCount: sortedEntries.length,
            itemBuilder: (context, index) {
              final entry = sortedEntries[index];
              final percentage = total > 0 ? (entry.value / total * 100) : 0;
              final color = colors[index % colors.length];

              return Padding(
                padding: const EdgeInsets.only(bottom: 12.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 16,
                          height: 16,
                          color: color,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          "${entry.key} (${percentage.toStringAsFixed(1)}%)",
                          style: const TextStyle(fontSize: 14),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    LinearProgressIndicator(
                      value: entry.value / total,
                      backgroundColor: Colors.grey.shade200,
                      valueColor: AlwaysStoppedAnimation<Color>(color),
                      minHeight: 10,
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _ChartData {
  final String label;
  final double value;

  _ChartData(this.label, this.value);
}

class _StatCard extends StatelessWidget {
  final String title;
  final int value;

  const _StatCard({
    required this.title,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    // Determine color and icon based on stat type
    IconData icon;
    Color color;

    switch (title) {
      case "Users":
        icon = Icons.people;
        color = Colors.blue;
        break;
      case "Trips":
        icon = Icons.directions_car;
        color = Colors.green;
        break;
      case "Drivers":
        icon = Icons.drive_eta;
        color = Colors.amber;
        break;
      case "Passengers":
        icon = Icons.person;
        color = Colors.purple;
        break;
      case "Vehicles":
        icon = Icons.local_taxi;
        color = Colors.teal;
        break;
      case "Pair Requests":
        icon = Icons.connect_without_contact;
        color = Colors.orange;
        break;
      case "Transactions":
        icon = Icons.payment;
        color = Colors.indigo;
        break;
      default:
        icon = Icons.analytics;
        color = Colors.grey;
    }

    return Card(
      elevation: 2,
      child: Container(
        height: 120,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: Colors.grey[700],
                      ),
                      softWrap: true,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(icon, color: color),
                ],
              ),
              const Spacer(),
              Text(
                value.toString(),
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
