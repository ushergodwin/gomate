import "package:flutter/material.dart";
import "package:gomate/config/theme.dart";
import "package:gomate/repositories/auth_repository.dart";
import "package:gomate/repositories/trip_repository.dart";
import "package:gomate/models/models.dart";
import "package:gomate/utils/session.dart";
import "package:gomate/widgets/wallet_quick_options.dart";
import "package:provider/provider.dart";
import "package:go_router/go_router.dart";
import "package:intl/intl.dart";

class GomateTab extends StatefulWidget {
  const GomateTab({super.key});

  @override
  State<GomateTab> createState() => _GomateTabState();
}

class _GomateTabState extends State<GomateTab> {
  bool _isDriver = false;
  bool _isPassenger = false;
  final TripRepository _tripRepository = TripRepository();
  List<Trip> _availableTrips = [];
  bool _isLoadingTrips = false;

  @override
  void initState() {
    super.initState();
    _checkUserRole();
  }

  Future<void> _checkUserRole() async {
    final sessionProvider =
        Provider.of<SessionProvider>(context, listen: false);
    final user = sessionProvider.currentUser();

    if (user != null) {
      // Use the role getter which prioritizes driver over passenger
      final userRole = user.role;
      final isDriver = userRole == UserRole.driver;
      final isPassenger = userRole == UserRole.passenger;

      if (mounted) {
        setState(() {
          _isDriver = isDriver;
          _isPassenger = isPassenger;
        });
      }

      // Load trips if user is a passenger
      if (isPassenger) {
        _loadAvailableTrips();
      }
    }
  }

  Future<void> _loadAvailableTrips() async {
    setState(() => _isLoadingTrips = true);
    try {
      final trips = await _tripRepository.findAvailableTrips();
      if (mounted) {
        setState(() {
          _availableTrips = trips;
          _isLoadingTrips = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoadingTrips = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error loading trips: $e")),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Image.asset(
          "assets/images/gomate-logo-o.png",
          height: 32,
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _isPassenger ? _loadAvailableTrips : () async {},
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Wallet Quick Options
                    const WalletQuickOptions(),
                    const SizedBox(height: 20),

                    // Role-based content (driver takes priority)
                    if (_isDriver) _buildDriverContent()
                    else if (_isPassenger) _buildPassengerContent()
                    else _buildDefaultContent(),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildPassengerContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Find Trips Card - Full Width (styled like wallet card)
        Card(
          elevation: 4,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          child: InkWell(
            onTap: () {
              context.push('/find-trips');
            },
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    AppTheme.primaryOrange.withOpacity(0.1),
                    AppTheme.primaryOrange.withOpacity(0.05),
                  ],
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryOrange.withOpacity(0.2),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.directions_car,
                      color: AppTheme.primaryOrange,
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'Find Trips',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Search and book available trips',
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () {
                      context.push('/find-trips');
                    },
                    icon: const Icon(Icons.arrow_forward_ios),
                    color: AppTheme.primaryOrange,
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 24),
        
        // Available Trips Section
        Text(
          "Available Trips",
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        
        if (_isLoadingTrips)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(32.0),
              child: CircularProgressIndicator(),
            ),
          )
        else if (_availableTrips.isEmpty)
          Center(
            child: Padding(
              padding: const EdgeInsets.all(32.0),
              child: Column(
                children: [
                  Icon(
                    Icons.directions_car_outlined,
                    size: 64,
                    color: Colors.grey[400],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    "No trips available at the moment",
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.grey[600],
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: () => context.push('/find-trips'),
                    icon: const Icon(Icons.search),
                    label: const Text("Search for trips"),
                  ),
                ],
              ),
            ),
          )
        else
          ..._availableTrips.map((trip) => _TripCard(
            trip: trip,
            onTap: () {
              context.push('/trips/show/${trip.id}', extra: trip);
            },
          )),
      ],
    );
  }

  Widget _buildDriverContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "Our Services",
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 12),
        Column(
          children: _buildDriverServiceItems()
              .map((item) => Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: item,
                  ))
              .toList(),
        ),
      ],
    );
  }

  Widget _buildDefaultContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "Our Services",
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 12),
        _ServiceCard(
          icon: Icons.directions_car,
          title: "Find Trips",
          subtitle: "Search and book available trips",
          onTap: () {
            context.push('/find-trips');
          },
        ),
      ],
    );
  }

  List<Widget> _buildDriverServiceItems() {
    return [
      _ServiceCard(
        icon: Icons.add_road,
        title: "Add Trip",
        subtitle: "Create a new trip route",
        onTap: () {
          context.push('/add-trip');
        },
      ),
      _ServiceCard(
        icon: Icons.list_alt,
        title: "Manage Trips",
        subtitle: "View and manage your trips",
        onTap: () {
          context.push('/trips');
        },
      ),
      _ServiceCard(
        icon: Icons.directions_car_filled,
        title: "Manage Vehicles",
        subtitle: "Add or update vehicles",
        onTap: () {
          context.push('/vehicles');
        },
      ),
      _ServiceCard(
        icon: Icons.handshake_outlined,
        title: "Trip Pairings",
        subtitle: "View passenger requests",
        onTap: () {
          context.push('/trip-pairs');
        },
      ),
    ];
  }

  @override
  void dispose() {
    super.dispose();
  }
}

// Trip Card widget (reused from find_trips_screen.dart)
class _TripCard extends StatelessWidget {
  final Trip trip;
  final VoidCallback onTap;

  const _TripCard({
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

class _ServiceCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ServiceCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                AppTheme.primaryOrange.withOpacity(0.1),
                AppTheme.primaryOrange.withOpacity(0.05),
              ],
            ),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.primaryOrange.withOpacity(0.2),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  color: AppTheme.primaryOrange,
                  size: 28,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: onTap,
                icon: const Icon(Icons.arrow_forward_ios),
                color: AppTheme.primaryOrange,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
