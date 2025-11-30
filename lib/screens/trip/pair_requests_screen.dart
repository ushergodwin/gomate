import 'package:flutter/material.dart';
import 'package:gomate/models/models.dart';
import 'package:gomate/repositories/auth_repository.dart';
import 'package:gomate/repositories/trip_pair_repository.dart';
import 'package:gomate/utils/loader.dart';
import 'package:gomate/utils/sms.dart';
import 'package:gomate/widgets/star_rating.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

class PairRequestsScreen extends StatefulWidget {
  final bool isDriver;
  final int userId;

  const PairRequestsScreen({
    super.key,
    required this.isDriver,
    required this.userId,
  });

  @override
  State<PairRequestsScreen> createState() => _PairRequestsScreenState();
}

class _PairRequestsScreenState extends State<PairRequestsScreen> {
  final _repository = TripPairRepository();
  List<TripPair> _requests = [];
  bool _isLoading = true;
  int? _driverId;
  final _authRepository = AuthRepository();

  @override
  void initState() {
    super.initState();
    _loadUserProfile();
  }

  Future<void> _loadRequests() async {
    setState(() => _isLoading = true);
    try {
      var requests = _requests;
      if (_driverId != null) {
        requests = await _repository.getDriverPairRequests(_driverId!);
      }
      setState(() => _requests = requests);
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _loadUserProfile() async {
    setState(() => _isLoading = true);
    try {
      final auth = AuthRepository();
      final driver = await auth.getDriver(widget.userId);
      if (driver != null) {
        setState(() {
          _driverId = driver.id;
        });
      } else {
        final passenger = await auth.getPassenger(widget.userId);
        if (passenger != null) {
          setState(() {});
        }
      }

      await _loadRequests();
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _ratePassenger(TripPair request) async {
    double ratingValue = 1.0;
    String comment = '';

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text("Rate Passenger"),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text("Please rate the passenger:"),
              StarRating(
                initialRating: ratingValue,
                onRatingChanged: (rating) {
                  ratingValue = rating;
                },
              ),
              const SizedBox(height: 8),
              TextField(
                decoration: const InputDecoration(
                  labelText: "Comment (optional)",
                ),
                onChanged: (value) {
                  comment = value;
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () async {
                if (ratingValue >= 1 && ratingValue <= 5) {
                  loader(context);
                  final passengerRating = PassengerRating(
                    id: 0, // Will be set by the database
                    passengerId: request.passengerId,
                    driverId: _driverId!,
                    ratingValue: ratingValue.toInt(),
                    comment: comment,
                    createdAt: DateTime.now(),
                  );

                  await _repository.submitPassengerRating(passengerRating);
                  if (!context.mounted) return;
                  Navigator.of(context).pop();
                  Navigator.of(context).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text("Thank you for your feedback!"),
                    ),
                  );
                }
              },
              child: const Text("Submit"),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: const Text("Cancel"),
            ),
          ],
        );
      },
    );
  }

  Future<void> _confirmCancellation(TripPair pair) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text("Confirm Cancellation"),
          content: const Text(
              "You are about to cancel this trip pair request? This action cannot be undone. Proceed?"),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text("No, Cancel"),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text("Yes, Proceed",
                  style: TextStyle(color: Colors.greenAccent)),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      await _updateStatus(pair, "canceled_by_driver");
    }
  }

  Future<void> _updateStatus(TripPair pair, String status) async {
    // Prompt for confirmation before updating status
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text("Confirm Pairing"),
          content: const Text(
            "You are about to accept this pair request. Once paired, the passenger will be notified to prepare to travel with you. Proceed?",
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text("No, Cancel"),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text("Yes, Proceed",
                  style: TextStyle(color: Colors.greenAccent)),
            ),
          ],
        );
      },
    );
    if (!mounted) return;

    loader(context);
    // Proceed only if confirmed
    if (confirmed == true) {
      try {
        if (status == 'paired') {
          await _repository.acceptPairRequest(
              pairId: pair.id,
              tripId: pair.tripId,
              passangerId: pair.passengerId);

          // send sms
          final message =
              "Hello ${pair.passenger?.user?.firstName}, Your travel request through Gomate has been accepted. Please login in the app for updates.";
          final recepient = pair.passenger?.user?.phoneNumber
              .replaceAll(RegExp(r'^0'), '256');

          final sms = Sms(recipients: recepient!, message: message);
          await sms.send();
          if (!mounted) return;
          Navigator.of(context).pop(true);
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            backgroundColor: Colors.green,
            content: Text(
              "You have successfully paired with the passenger.",
              style: TextStyle(color: Colors.white),
            ),
          ));
        } else {
          await _repository.updatePairStatus(pairId: pair.id, status: status);
          // send sms
          final message =
              "Hello ${pair.passenger?.user?.firstName}, Your travel request through Gomate has been canceled. Sorry about that!";
          final recepient = pair.passenger?.user?.phoneNumber
              .replaceAll(RegExp(r'^0'), '256');

          final sms = Sms(recipients: recepient!, message: message);
          await sms.send();
          if (!mounted) return;
          Navigator.of(context).pop(true);

          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            backgroundColor: Colors.green,
            content: Text(
              "Trip pair request canceled successfully!",
              style: TextStyle(color: Colors.white),
            ),
          ));
        }
        _loadRequests();
      } catch (e) {
        if (!mounted) return;
        Navigator.of(context).pop(true);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("My Trip Pairings"),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _requests.isEmpty
              ? const Center(
                  child: Text(
                    "You do not have any pending pair requests",
                    style: TextStyle(fontSize: 16),
                  ),
                )
              : ListView.builder(
                  itemCount: _requests.length,
                  padding: const EdgeInsets.all(16),
                  itemBuilder: (context, index) {
                    final request = _requests[index];
                    return Card(
                      elevation: 4,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        "${request.passenger?.user?.firstName} ${request.passenger?.user?.lastName}",
                                        style: const TextStyle(
                                          fontSize: 20,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Padding(
                                        padding: const EdgeInsets.only(bottom: 8),
                                        child: Row(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            const Padding(
                                              padding: EdgeInsets.only(top: 2),
                                              child: Icon(Icons.payment,
                                                  size: 16, color: Colors.grey),
                                            ),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    "Payment Method",
                                                    style: TextStyle(
                                                      color: Colors.grey[600],
                                                      fontSize: 12,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 2),
                                                  Text(
                                                    request.paymentMethod,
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
                                      ),
                                      Padding(
                                        padding: const EdgeInsets.only(bottom: 8),
                                        child: Row(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            const Padding(
                                              padding: EdgeInsets.only(top: 2),
                                              child: Icon(Icons.circle_outlined,
                                                  size: 16, color: Colors.grey),
                                            ),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    "Origin",
                                                    style: TextStyle(
                                                      color: Colors.grey[600],
                                                      fontSize: 12,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 2),
                                                  Text(
                                                    request.trip?.origin ?? 'N/A',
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
                                      ),
                                      Padding(
                                        padding: const EdgeInsets.only(bottom: 8),
                                        child: Row(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            const Padding(
                                              padding: EdgeInsets.only(top: 2),
                                              child: Icon(Icons.location_on,
                                                  size: 16, color: Colors.grey),
                                            ),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    "Destination",
                                                    style: TextStyle(
                                                      color: Colors.grey[600],
                                                      fontSize: 12,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 2),
                                                  Text(
                                                    request.trip?.destination ?? 'N/A',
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
                                      ),
                                      const SizedBox(height: 8),
                                      // Passenger details
                                      if (request.passenger != null) ...[
                                        FutureBuilder<double>(
                                          future: _authRepository
                                              .getPassengerAverageRating(
                                                  request.passenger!.id),
                                          builder: (context, snapshot) {
                                            if (snapshot.connectionState ==
                                                ConnectionState.waiting) {
                                              return const CircularProgressIndicator();
                                            } else if (snapshot.hasError) {
                                              return const Text(
                                                  "Error fetching rating");
                                            } else {
                                              final passengerRating =
                                                  snapshot.data ?? 0.0;
                                              return Row(
                                                children: [
                                                  const Icon(Icons.star,
                                                      size: 16,
                                                      color: Colors.amber),
                                                  const SizedBox(width: 4),
                                                  Text(
                                                    "Rating: ${passengerRating.toStringAsFixed(1)}",
                                                    style: TextStyle(
                                                        color:
                                                            Colors.grey[600]),
                                                  ),
                                                ],
                                              );
                                            }
                                          },
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                if (request.pairStatus == "pending")
                                  Row(
                                    children: [
                                      IconButton(
                                        icon: const Icon(Icons.check,
                                            color: Colors.green),
                                        onPressed: () =>
                                            _updateStatus(request, "paired"),
                                      ),
                                      IconButton(
                                        icon: const Icon(Icons.close,
                                            color: Colors.red),
                                        onPressed: () =>
                                            _confirmCancellation(request),
                                      ),
                                    ],
                                  )
                              ],
                            ),
                            const Divider(),
                            Text(
                              "Status: ${request.pairStatus}",
                              style: TextStyle(
                                color: _getStatusColor(request.pairStatus),
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  "Requested: ${DateFormat('MMM dd, HH:mm').format(request.actionAt)}",
                                  style: TextStyle(
                                    color: Colors.grey[600],
                                    fontSize: 14,
                                  ),
                                ),
                                if (request.pairStatus == "paired")
                                  IconButton(
                                    icon: Icon(
                                      Icons.call,
                                      color: Theme.of(context).primaryColor,
                                    ),
                                    onPressed: () => launchUrl(Uri.parse(
                                        "tel://${request.passenger?.user?.phoneNumber}")),
                                  ),
                                if (request.pairStatus == "paired" &&
                                    widget.isDriver)
                                  TextButton(
                                    onPressed: () => _ratePassenger(request),
                                    child: const Text("Rate"),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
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
