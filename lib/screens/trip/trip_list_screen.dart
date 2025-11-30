import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:go_router/go_router.dart';
import 'package:gomate/models/models.dart';
import 'package:gomate/repositories/trip_repository.dart';
import 'package:intl/intl.dart';

class TripListScreen extends StatefulWidget {
  final int driverId;

  const TripListScreen({
    super.key,
    required this.driverId,
  });

  @override
  State<TripListScreen> createState() => _TripListScreenState();
}

class _TripListScreenState extends State<TripListScreen> {
  List<Trip> _trips = [];
  bool _isLoading = true;
  final TripRepository _tripRepository = TripRepository();

  @override
  void initState() {
    super.initState();
    _loadTrips();
  }

  Future<void> _loadTrips() async {
    if (mounted) {
      setState(() => _isLoading = true);
    }
    try {
      final trips = await _tripRepository.getDriverTrips(widget.driverId);
      if (mounted) {
        setState(() => _trips = trips);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error loading trips: $e")),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _showPassengers(int tripId) async {
    try {
      final passengers = await _tripRepository.getTripPassengers(tripId);
      if (passengers.isEmpty) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("No passengers found for this trip."),
            backgroundColor: Colors.orange,
          ),
        );
      } else {
        if (!mounted) return;
        showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          builder: (context) {
            return Container(
              padding: const EdgeInsets.all(16),
              height: MediaQuery.of(context).size.height * 0.5,
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    "Passengers",
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.black,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: ListView.builder(
                      itemCount: passengers.length,
                      itemBuilder: (context, index) {
                        final passenger = passengers[index];
                        return Card(
                          margin: const EdgeInsets.symmetric(vertical: 8),
                          elevation: 2,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: ListTile(
                            contentPadding: const EdgeInsets.all(16),
                            title: Text(
                              "${passenger.passenger?.user?.firstName} ${passenger.passenger?.user?.lastName}",
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            subtitle: Text(
                              "Phone: ${passenger.passenger?.user?.phoneNumber}",
                              style: const TextStyle(
                                fontSize: 14,
                                color: Colors.grey,
                              ),
                            ),
                            leading: CircleAvatar(
                              backgroundColor: Colors.blueAccent,
                              child: Text(
                                passenger.passenger?.user?.firstName[0] ?? '',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Error fetching passengers: $e"),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  String _getTripStatus(Trip trip) {
    // Calculate status on the fly to ensure accuracy
    // If trip is completed or in_progress, use stored status
    if (trip.tripStatus == 'completed' || trip.tripStatus == 'in_progress') {
      return trip.tripStatus;
    }

    // Check if trip should be expired
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final departureDate = DateTime(
      trip.departure.year,
      trip.departure.month,
      trip.departure.day,
    );

    // If departure date is in the past and trip hasn't been started, it's expired
    if (departureDate.isBefore(today) && trip.startedAt == null) {
      return 'expired';
    }

    // Otherwise return the stored status
    return trip.tripStatus;
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'expired':
        return Colors.red;
      case 'active':
        return Colors.green;
      case 'upcoming':
        return Colors.blue;
      case 'in_progress':
        return Colors.orange;
      case 'completed':
        return Colors.grey;
      default:
        return Colors.grey;
    }
  }

  /// Check if the "Start Trip" button should be shown
  /// Button should only appear if:
  /// 1. Trip hasn't been started (startedAt is null and status is not 'in_progress')
  /// 2. Departure date is not in the past
  /// 3. Trip is not expired
  bool _shouldShowStartTripButton(Trip trip) {
    final status = _getTripStatus(trip);
    
    // Don't show if trip is completed or expired
    if (status == 'completed' || status == 'expired') {
      return false;
    }

    // Show "End Trip" button if trip is in progress
    if (status == 'in_progress') {
      return true;
    }

    // For "Start Trip" button, check:
    // 1. Trip hasn't been started (startedAt is null)
    // 2. Departure date is not in the past
    final now = DateTime.now();
    final departureDate = DateTime(
      trip.departure.year,
      trip.departure.month,
      trip.departure.day,
    );
    final today = DateTime(now.year, now.month, now.day);

    final hasNotStarted = trip.startedAt == null && status != 'in_progress';
    final departureNotInPast = departureDate.isAfter(today) || departureDate.isAtSameMomentAs(today);

    return hasNotStarted && departureNotInPast;
  }

  void _handleTripAction(Trip trip) {
    if (kIsWeb) {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (BuildContext context) {
          return AlertDialog(
            title: const Text("Feature Availability"),
            content: const Text(
              "This feature is only available on the mobile app. Please download the app to start or end trips.",
            ),
            actions: [
              TextButton(
                child: const Text('OK'),
                onPressed: () {
                  Navigator.of(context).pop();
                },
              ),
            ],
          );
        },
      );
      return;
    }

    context.push('/start-trip/${trip.id}', extra: trip);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("My Trips"),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            if (Navigator.canPop(context)) {
              context.pop();
            } else {
              context.go('/trip-settings');
            }
          },
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadTrips,
              child: _trips.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text(
                            "No trips found",
                            style: TextStyle(fontSize: 18),
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton.icon(
                            onPressed: () {
                              context
                                  .push('/add-trip')
                                  .then((_) => _loadTrips());
                            },
                            icon: const Icon(Icons.add),
                            label: const Text("Add Trip"),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _trips.length,
                      itemBuilder: (context, index) {
                        final trip = _trips[index];
                        return Card(
                          margin: const EdgeInsets.only(bottom: 16),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        "UGX ${NumberFormat("#,###").format(trip.amount)}",
                                        style: const TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    IconButton(
                                      icon: Icon(Icons.people,
                                          color:
                                              Theme.of(context).primaryColor),
                                      onPressed: () => _showPassengers(trip.id),
                                      tooltip: "View Passengers",
                                    ),
                                    if (_getTripStatus(trip) != 'completed' && 
                                        _getTripStatus(trip) != 'expired')
                                      IconButton(
                                        icon: const Icon(Icons.edit),
                                        onPressed: () {
                                          context
                                              .push('/edit-trip/${trip.id}',
                                                  extra: trip)
                                              .then((_) => _loadTrips());
                                        },
                                        tooltip: "Edit Trip",
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      "Status: ${_getTripStatus(trip)}",
                                      style: TextStyle(
                                        color: _getStatusColor(
                                            _getTripStatus(trip)),
                                      ),
                                    ),
                                    if (_shouldShowStartTripButton(trip))
                                      Container(
                                        height: 36,
                                        constraints:
                                            const BoxConstraints(maxWidth: 120),
                                        child: ElevatedButton.icon(
                                          onPressed: () =>
                                              _handleTripAction(trip),
                                          icon: Icon(
                                            trip.tripStatus == 'in_progress'
                                                ? Icons.stop
                                                : Icons.play_arrow,
                                            size: 18,
                                          ),
                                          label: Text(
                                            trip.tripStatus == 'in_progress'
                                                ? "End Trip"
                                                : "Start Trip",
                                          ),
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor:
                                                trip.tripStatus == 'in_progress'
                                                    ? Colors.red
                                                    : Colors.green,
                                            foregroundColor: Colors.white,
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 12,
                                              vertical: 0,
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  DateFormat('MMM dd, yyyy')
                                      .format(trip.departure),
                                  style: TextStyle(
                                    color: Colors.grey[600],
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Padding(
                                      padding: EdgeInsets.only(top: 2),
                                      child: Icon(Icons.circle_outlined, size: 16),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            "From",
                                            style: TextStyle(
                                              color: Colors.grey[600],
                                              fontSize: 12,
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
                                      child: Icon(Icons.location_on, size: 16),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            "To",
                                            style: TextStyle(
                                              color: Colors.grey[600],
                                              fontSize: 12,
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
                                const SizedBox(height: 8),
                                Text(
                                  "Start Time: ${trip.startTime}",
                                  style: TextStyle(color: Colors.grey[600]),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          context.push('/add-trip').then((_) => _loadTrips());
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}
