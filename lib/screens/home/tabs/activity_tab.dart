import "package:flutter/material.dart";
import "package:gomate/models/models.dart";
import "package:gomate/repositories/trip_pair_repository.dart";
import "package:gomate/repositories/auth_repository.dart";
import "package:gomate/utils/session.dart";
import "package:provider/provider.dart";
import "package:intl/intl.dart";
import "package:gomate/config/theme.dart";
import "package:go_router/go_router.dart";

class ActivityTab extends StatefulWidget {
  const ActivityTab({super.key});

  @override
  State<ActivityTab> createState() => _ActivityTabState();
}

class _ActivityTabState extends State<ActivityTab> {
  final TripPairRepository _tripPairRepository = TripPairRepository();
  final AuthRepository _authRepository = AuthRepository();
  List<TripPair> _pairRequests = [];
  bool _isLoading = true;
  bool _hasError = false;
  String _errorMessage = "";
  bool _isDriver = false;

  @override
  void initState() {
    super.initState();
    _fetchUserActivity();
  }

  Future<void> _fetchUserActivity() async {
    setState(() {
      _isLoading = true;
      _hasError = false;
    });

    try {
      final sessionProvider =
          Provider.of<SessionProvider>(context, listen: false);
      final user = sessionProvider.currentUser();

      if (user == null) {
        throw Exception("User not logged in");
      }

      // Check user role - driver takes priority
      final userRole = user.role;
      _isDriver = userRole == UserRole.driver;
      
      if (_isDriver) {
        // For drivers, fetch driver pair requests
        final driver = await _authRepository.getDriver(user.id);
        
        if (driver?.id == null) {
          setState(() {
            _isLoading = false;
            _pairRequests = [];
          });
          return;
        }

        final pairRequests = await _tripPairRepository
            .getDriverPairRequests(driver!.id);

        // Sort activities by most recent first
        pairRequests.sort((a, b) => b.actionAt.compareTo(a.actionAt));

        setState(() {
          _pairRequests = pairRequests;
          _isLoading = false;
        });
        return;
      }

      // For passengers, show passenger activity
      final passenger = await _authRepository.getPassenger(user.id);

      if (passenger?.id == null) {
        setState(() {
          _isLoading = false;
          _pairRequests = [];
        });
        return;
      }

      final pairRequests = await _tripPairRepository
          .getPassengerPairRequests(passenger!.id, statusFilter: [
        'paired',
        'cancelled_by_passanger',
        'cancelled_by_driver',
        'pending'
      ]);

      // Sort activities by most recent first
      pairRequests.sort((a, b) => b.actionAt.compareTo(a.actionAt));

      setState(() {
        _pairRequests = pairRequests;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
        _hasError = true;
        _errorMessage = e.toString();
      });
    }
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("My Activity"),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _fetchUserActivity,
            tooltip: "Refresh",
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _fetchUserActivity,
          child: _buildContent(),
        ),
      ),
    );
  }

  Widget _buildContent() {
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
                size: 50,
                color: Colors.red,
              ),
              const SizedBox(height: 16),
              Text(
                "Error loading activities",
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
                onPressed: _fetchUserActivity,
                icon: const Icon(Icons.refresh),
                label: const Text("Try Again"),
              ),
            ],
          ),
        ),
      );
    }

    if (_pairRequests.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          SizedBox(
            height: MediaQuery.of(context).size.height * 0.7,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.directions_car_outlined,
                      size: 80,
                      color: Colors.grey[400],
                    ),
                    const SizedBox(height: 24),
                    Text(
                      "No Activity Yet",
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      _isDriver
                          ? "All your trip pair requests and passenger bookings will appear here."
                          : "All your completed and canceled trips will appear here. Start by finding a trip to join!",
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: Colors.grey[600],
                          ),
                      textAlign: TextAlign.center,
                    ),
                    // const SizedBox(height: 32),
                    // ElevatedButton.icon(
                    //   onPressed: () {
                    //     // Navigate to find trips screen
                    //     context.go('/find-trips');
                    //   },
                    //   icon: const Icon(Icons.search),
                    //   label: const Text("Find a Trip"),
                    //   style: ElevatedButton.styleFrom(
                    //     padding: const EdgeInsets.symmetric(
                    //       horizontal: 24,
                    //       vertical: 12,
                    //     ),
                    //   ),
                    // ),
                  ],
                ),
              ),
            ),
          ),
        ],
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _pairRequests.length,
      physics: const AlwaysScrollableScrollPhysics(),
      itemBuilder: (context, index) {
        final request = _pairRequests[index];
        return _buildActivityCard(request);
      },
    );
  }

  Widget _buildActivityCard(TripPair request) {
    Color statusColor;
    String statusText;
    IconData statusIcon;

    switch (request.pairStatus) {
      case "paired":
        statusColor = Colors.green;
        statusText = "Paired";
        statusIcon = Icons.check_circle;
        break;
      case "cancelled_by_passanger":
        statusColor = Colors.red;
        statusText = "Cancelled by You";
        statusIcon = Icons.cancel;
        break;
      case "cancelled_by_driver":
        statusColor = Colors.orange;
        statusText = "Cancelled by Driver";
        statusIcon = Icons.cancel_outlined;
        break;
      case "pending":
      default:
        statusColor = Colors.blue;
        statusText = "Pending";
        statusIcon = Icons.pending;
        break;
    }

    return Card(
      elevation: 1,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        onTap: () {
          context.push('/activity/${request.id}', extra: request);
        },
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              // Status Icon
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: statusColor.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  statusIcon,
                  color: statusColor,
                  size: 24,
                ),
              ),
              const SizedBox(width: 16),
              // Main Content
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            "${request.trip?.origin ?? 'Unknown'} → ${request.trip?.destination ?? 'Unknown'}",
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: Colors.black87,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (request.trip?.amount != null)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.green.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              NumberFormat("#,###").format(request.trip!.amount),
                              style: TextStyle(
                                color: Colors.green[700],
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: statusColor.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            statusText,
                            style: TextStyle(
                              color: statusColor,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          "•",
                          style: TextStyle(
                            color: Colors.grey[400],
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _isDriver
                                ? "${request.passenger?.user?.firstName ?? 'Passenger'} ${request.passenger?.user?.lastName ?? ''}"
                                : "${request.driver?.firstName ?? 'Driver'} ${request.driver?.lastName ?? ''}",
                            style: TextStyle(
                              color: Colors.grey[600],
                              fontSize: 13,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      DateFormat('MMM dd, yyyy • hh:mm a').format(request.actionAt),
                      style: TextStyle(
                        color: Colors.grey[500],
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              // Chevron
              Icon(
                Icons.chevron_right,
                color: Colors.grey[400],
                size: 24,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
