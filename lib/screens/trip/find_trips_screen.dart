import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:gomate/models/models.dart';
import 'package:gomate/repositories/trip_repository.dart';
import 'package:intl/intl.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'dart:async';
// Import for SystemChannels

class FindTripsScreen extends StatefulWidget {
  const FindTripsScreen({super.key});

  @override
  State<FindTripsScreen> createState() => _FindTripsScreenState();
}

class _FindTripsScreenState extends State<FindTripsScreen> {
  final _tripRepository = TripRepository();
  List<Trip> _trips = [];
  bool _isLoading = true;
  String? _searchOrigin;
  // ignore: unused_field
  GoogleMapController? _mapController;
  Set<Marker> _markers = {};
  final FocusNode _originFocusNode = FocusNode();
  final FocusNode _destinationFocusNode = FocusNode();
  bool _isKeyboardVisible = false;
  double _maxChildSize = 0.9; // Add this variable to control maxChildSize
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _loadTrips();
    _originFocusNode.addListener(_onFocusChange);
    _destinationFocusNode.addListener(_onFocusChange);
    // Listen for keyboard visibility changes
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkKeyboardVisibility();
    });
  }

  @override
  void dispose() {
    _originFocusNode.dispose();
    _destinationFocusNode.dispose();
    _searchController.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  void _onFocusChange() {
    _checkKeyboardVisibility();
    setState(() {});
    if (_originFocusNode.hasFocus ||
        _destinationFocusNode.hasFocus ||
        _isKeyboardVisible) {
      _maxChildSize = 0.9;
    } else {
      _maxChildSize = 0.6;
    }
  }

  void _checkKeyboardVisibility() {
    final keyboardVisible = MediaQuery.of(context).viewInsets.bottom > 0;
    setState(() {
      _isKeyboardVisible = keyboardVisible;
    });
  }

  Future<void> _loadTrips() async {
    setState(() => _isLoading = true);
    try {
      List<Trip> trips;

      if (_searchOrigin != null) {
        // If searching by origin/destination, use regular search
        trips = await _tripRepository.findAvailableTrips(
          originOrDestination: _searchOrigin,
        );
      } else {
        // Fallback to regular search without filters
        trips = await _tripRepository.findAvailableTrips();
      }

      setState(() {
        _trips = trips;
        _updateMarkers();
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error loading trips: $e")),
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _updateMarkers() {
    _markers = _trips.map((trip) {
      return Marker(
        markerId: MarkerId('trip_${trip.id}'),
        position: LatLng(trip.originLat, trip.originLng),
        infoWindow: InfoWindow(
          title: "UGX ${NumberFormat("#,###").format(trip.amount)}",
          snippet: "${trip.origin} → ${trip.destination}",
        ),
        onTap: () => _showTripDetails(trip),
      );
    }).toSet();
  }

  void _showTripDetails(Trip trip) {
    context.push('/trips/show/${trip.id}', extra: trip);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Find Trips"),
      ),
      body: Stack(
        children: [
          GoogleMap(
            initialCameraPosition: const CameraPosition(
              target: LatLng(0.3476, 32.5825), // Default to Kampala
              zoom: 14,
            ),
            onMapCreated: (controller) => _mapController = controller,
            markers: _markers,
            myLocationEnabled: false, // Disable location features
            myLocationButtonEnabled: false,
          ),
          DraggableScrollableSheet(
            initialChildSize: 0.6,
            minChildSize: 0.1,
            maxChildSize: _maxChildSize,
            builder: (context, scrollController) => Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(16)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 10,
                    offset: const Offset(0, -5),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Container(
                    height: 4,
                    width: 40,
                    margin: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  Expanded(
                    child: ListView(
                      controller: scrollController,
                      padding: const EdgeInsets.all(16),
                      children: [
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                TextField(
                                  controller: _searchController,
                                  decoration: const InputDecoration(
                                    labelText:
                                        "Search by origin or destination",
                                    prefixIcon: Icon(Icons.search),
                                    border: OutlineInputBorder(),
                                  ),
                                  onChanged: (value) {
                                    if (_debounce?.isActive ?? false) {
                                      _debounce!.cancel();
                                    }
                                    _debounce = Timer(
                                        const Duration(milliseconds: 400), () {
                                      if (value.trim().isNotEmpty) {
                                        setState(() {
                                          _searchOrigin = value.trim();
                                        });
                                        _loadTrips();
                                      } else {
                                        setState(() {
                                          _searchOrigin = null;
                                        });
                                        _loadTrips();
                                      }
                                    });
                                  },
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        if (_isLoading)
                          const Center(child: CircularProgressIndicator())
                        else if (_trips.isEmpty)
                          const Center(
                            child: Padding(
                              padding: EdgeInsets.all(32),
                              child: Text(
                                "No active trips found",
                                style: TextStyle(
                                  fontSize: 16,
                                  color: Colors.grey,
                                ),
                              ),
                            ),
                          )
                        else
                          ...(_trips.map((trip) => _buildTripCard(trip))),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTripCard(Trip trip) => TripCard(
        trip: trip,
        onTap: () => _showTripDetails(trip),
      );
}

class TripCard extends StatelessWidget {
  final Trip trip;
  final VoidCallback onTap;

  const TripCard({
    super.key,
    required this.trip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final departureTime = DateFormat.jm().format(
      DateTime.parse(
        "${trip.departure.toString().substring(0, 10)} ${trip.startTime}",
      ),
    );
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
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
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.green.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.green),
                    ),
                    child: Text(
                      DateFormat('MMM dd').format(trip.departure),
                      style: const TextStyle(
                        color: Colors.green,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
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
              const SizedBox(height: 12),
              Text(
                "Departure: $departureTime",
                style: TextStyle(
                  color: Colors.grey[600],
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
