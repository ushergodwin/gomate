import 'package:flutter/material.dart';
import 'package:gomate/models/models.dart';
import 'package:gomate/repositories/auth_repository.dart';
import 'package:gomate/utils/loader.dart';
import 'package:gomate/utils/session.dart';
import 'package:gomate/providers/wallet_provider.dart';
import 'package:intl/intl.dart';
import 'package:gomate/widgets/payment_method_sheet.dart';
import 'package:gomate/repositories/trip_pair_repository.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';

class TripDetailsScreen extends StatefulWidget {
  final Trip trip;

  const TripDetailsScreen({
    super.key,
    required this.trip,
  });

  @override
  State<TripDetailsScreen> createState() => _TripDetailsScreenState();
}

class _TripDetailsScreenState extends State<TripDetailsScreen> {
  final _pairRepository = TripPairRepository();
  TripPair? _existingPair;
  bool _isLoading = false;
  int? _passengerId;

  @override
  void initState() {
    super.initState();
    _checkExistingPair();
  }

  Future<void> _checkExistingPair({int? passengerId}) async {
    final sessionProvider =
        Provider.of<SessionProvider>(context, listen: false);

    if (passengerId == null) {
      final auth = AuthRepository();
      final passenger =
          await auth.getPassenger(sessionProvider.currentUser()!.id);
      passengerId = passenger?.id;
    }
    // Ensure passengerId is not null before making the request
    if (passengerId != null) {
      final pair = await _pairRepository.getExistingPairRequest(
        tripId: widget.trip.id,
        passengerId: passengerId,
      );
      setState(() => _existingPair = pair);
      setState(() => _passengerId = passengerId);
    }
  }

  Future<void> _showPaymentSheet() async {
    // Load wallet before showing payment sheet
    final sessionProvider = Provider.of<SessionProvider>(context, listen: false);
    final user = sessionProvider.currentUser();

    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please log in to continue'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final walletProvider = Provider.of<WalletProvider>(context, listen: false);
    await walletProvider.loadWallet(user.id);

    if (!mounted) return;

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => PaymentMethodSheet(
        onMethodSelected: _createPairRequest,
        isLoading: _isLoading,
        wallet: walletProvider.wallet,
        tripAmount: widget.trip.amount,
      ),
    );
  }

  Future<void> _createPairRequest(String paymentMethod) async {
    final sessionProvider =
        Provider.of<SessionProvider>(context, listen: false);
    final currentUserId = sessionProvider.currentUser()?.id;

    if (currentUserId == null) {
      context.pop(); // Close payment sheet
      return;
    }

    setState(() => _isLoading = true);
    try {
      loader(context);
      final auth = AuthRepository();

      if (_passengerId == null) {
        final passenger = await auth.getPassenger(currentUserId);
        setState(() => _passengerId = passenger?.id);
      }

      // get driver
      final driver = await auth.getDriver(currentUserId);
      if (driver != null && driver.id == widget.trip.driverId) {
        throw "User owns trip";
      }

      if (_passengerId == null) {
        throw "User is not registered as a passenger";
      }
      // Ensure passengerId is not null before making the request
      await _pairRepository.createPairRequest(
        tripId: widget.trip.id,
        passengerId: _passengerId!,
        driverId: widget.trip.driverId,
        paymentMethod: paymentMethod,
      );

      if (!mounted) return;
      context.pop(); // Close loader
      context.pop(); // Close payment sheet
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Pairing Request sent successfully!"),
          backgroundColor: Colors.green,
        ),
      );
      _checkExistingPair();
    } catch (e) {
      if (!mounted) return;
      context.pop(); // Close loader
      context.pop(); // Close payment sheet
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Error: $e"),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final sessionProvider = Provider.of<SessionProvider>(context);
    final isOwnTrip = widget.trip.driverId == sessionProvider.currentUser()?.id;
    final departureTime = DateFormat.jm().format(
      DateTime.parse(
        "${widget.trip.departure.toString().substring(0, 10)} ${widget.trip.startTime}",
      ),
    );
    return Scaffold(
      appBar: AppBar(
        title: const Text("Trip Details"),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            if (Navigator.canPop(context)) {
              context.pop();
            } else {
              context.go('/find-trips');
            }
          },
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Price and Date Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Text(
                    "UGX ${NumberFormat("#,###").format(widget.trip.amount)}",
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    DateFormat('MMMM dd, yyyy').format(widget.trip.departure),
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Trip Details Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "Trip Details",
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildDetailRow(
                    icon: Icons.circle_outlined,
                    title: "From",
                    value: widget.trip.origin,
                  ),
                  const SizedBox(height: 16),
                  _buildDetailRow(
                    icon: Icons.location_on,
                    title: "To",
                    value: widget.trip.destination,
                  ),
                  const SizedBox(height: 16),
                  _buildDetailRow(
                    icon: Icons.access_time,
                    title: "Departure Time",
                    value: departureTime,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Vehicle Details Card
          if (widget.trip.vehicle != null)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "Vehicle Details",
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.network(
                        widget.trip.vehicle!.vehiclePicture!,
                        height: 200,
                        width: double.infinity,
                        fit: BoxFit.cover,
                      ),
                    ),
                    const SizedBox(height: 16),
                    _buildDetailRow(
                      icon: Icons.directions_car,
                      title: "Vehicle",
                      value: widget.trip.vehicle!.vehicleName,
                    ),
                    const SizedBox(height: 16),
                    _buildDetailRow(
                      icon: Icons.numbers,
                      title: "Registration",
                      value: widget.trip.vehicle!.vehicleRegNo,
                    ),
                  ],
                ),
              ),
            ),

          // Driver Details Card
          if (widget.trip.driver != null)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "Driver Details",
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 30,
                          backgroundColor: Colors.orange.withOpacity(0.1),
                          child: Text(
                            "${widget.trip.driver!.user!.firstName[0]}${widget.trip.driver!.user!.lastName[0]}",
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: Colors.orange,
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "${widget.trip.driver!.user!.firstName} ${widget.trip.driver!.user!.lastName}",
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              if (widget.trip.driver!.rating != null) ...[
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    Icon(
                                      Icons.star,
                                      size: 16,
                                      color: Colors.amber[600],
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      widget.trip.driver!.rating!
                                          .toStringAsFixed(1),
                                      style: TextStyle(
                                        color: Colors.grey[600],
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (_existingPair != null &&
                        _existingPair?.pairStatus == 'paired') ...[
                      const SizedBox(height: 16),
                      _buildDetailRow(
                        icon: Icons.phone,
                        title: "Phone",
                        value: widget.trip.driver!.user!.phoneNumber,
                      ),
                    ],
                    const SizedBox(height: 16),
                    _buildDetailRow(
                      icon: Icons.badge,
                      title: "License",
                      value: widget.trip.driver!.licenseNumber,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
      bottomNavigationBar: !isOwnTrip
          ? Container(
              padding: const EdgeInsets.all(16),
              child: _existingPair != null
                  ? _buildPairStatus(_existingPair!)
                  : ElevatedButton(
                      onPressed: _isLoading ? null : _showPaymentSheet,
                      child: _isLoading
                          ? const CircularProgressIndicator()
                          : const Text("Pair with Driver"),
                    ),
            )
          : null,
    );
  }

  Widget _buildDetailRow({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(icon, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                  softWrap: true,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPairStatus(TripPair pair) {
    final color = _getStatusColor(pair.pairStatus);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            "Request ${pair.pairStatus}",
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          if (pair.pairStatus == "pending")
            TextButton(
              onPressed: () => _pairRepository
                  .updatePairStatus(
                    pairId: pair.id,
                    status: "canceled_by_passenger",
                  )
                  .then((_) => _checkExistingPair()),
              child: const Text("Cancel Request"),
            ),
        ],
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case "pending":
        return Colors.orange;
      case "paired":
        return Colors.green;
      default:
        return Colors.red;
    }
  }
}
