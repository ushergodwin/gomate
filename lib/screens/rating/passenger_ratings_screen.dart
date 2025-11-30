import 'package:flutter/material.dart';
import 'package:gomate/config/theme.dart';
import 'package:gomate/models/models.dart';
import 'package:gomate/repositories/auth_repository.dart';
import 'package:gomate/repositories/passenger_rating_repository.dart';
import 'package:gomate/utils/session.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:flutter/foundation.dart';

class PassengerRatingsScreen extends StatefulWidget {
  const PassengerRatingsScreen({super.key});

  @override
  State<PassengerRatingsScreen> createState() => _PassengerRatingsScreenState();
}

class _PassengerRatingsScreenState extends State<PassengerRatingsScreen> {
  final AuthRepository _authRepository = AuthRepository();
  final PassengerRatingRepository _passengerRatingRepository =
      PassengerRatingRepository();
  bool _isLoading = true;
  bool _hasError = false;
  String _errorMessage = "";
  List<PassengerRating> _ratings = [];
  double _averageRating = 0.0;
  User? _user;
  Passenger? _passenger;

  @override
  void initState() {
    super.initState();
    _loadPassengerRatings();
  }

  Future<void> _loadPassengerRatings() async {
    setState(() {
      _isLoading = true;
      _hasError = false;
    });

    try {
      final sessionProvider =
          Provider.of<SessionProvider>(context, listen: false);
      _user = sessionProvider.currentUser();

      if (kDebugMode) {
        print("User: ${_user?.toJson()}");
        print("Has passenger: ${_user?.passenger != null}");
        if (_user?.passenger != null) {
          print("Passenger ID: ${_user?.passenger?.id}");
        }
      }

      if (_user == null) {
        throw Exception("User not logged in");
      }

      if (_user!.passenger == null) {
        throw Exception("User is not a passenger");
      }

      _passenger = _user!.passenger;

      // Get all passenger ratings using the repository
      final ratings = await _passengerRatingRepository
          .getPassengerRatings(_user!.passenger!.id);

      // Calculate average rating
      double averageRating =
          await _authRepository.getPassengerAverageRating(_user!.passenger!.id);

      setState(() {
        _ratings = ratings;
        _averageRating = averageRating;
        _isLoading = false;
      });
    } catch (e) {
      if (kDebugMode) {
        print("Error loading passenger ratings: $e");
      }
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
        title: const Text("My Ratings"),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadPassengerRatings,
            tooltip: "Refresh Ratings",
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _loadPassengerRatings,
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
                "Error loading ratings",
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
                onPressed: _loadPassengerRatings,
                icon: const Icon(Icons.refresh),
                label: const Text("Try Again"),
              ),
            ],
          ),
        ),
      );
    }

    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        // Rating summary
        SliverToBoxAdapter(
          child: _buildRatingSummary(),
        ),

        // Ratings list
        _ratings.isEmpty
            ? SliverFillRemaining(
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.star_border,
                        size: 80,
                        color: Colors.grey[400],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        "No Ratings Yet",
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        "You haven't received any ratings from drivers yet.",
                        style: TextStyle(color: Colors.grey[600]),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              )
            : SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    return _buildRatingItem(_ratings[index]);
                  },
                  childCount: _ratings.length,
                ),
              ),
      ],
    );
  }

  Widget _buildRatingSummary() {
    if (_user == null) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 10,
            spreadRadius: 1,
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 30,
                backgroundColor: Colors.blue.withOpacity(0.2),
                child: Text(
                  _user!.firstName.substring(0, 1),
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.blue,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "${_user!.firstName} ${_user!.lastName}",
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (_passenger != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        "Passenger Since: ${DateFormat.yMMMd().format(_passenger!.createdAt)}",
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                _averageRating.toStringAsFixed(1),
                style: const TextStyle(
                  fontSize: 48,
                  fontWeight: FontWeight.bold,
                  color: Colors.blue,
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: List.generate(5, (index) {
                      return Icon(
                        index < _averageRating.floor()
                            ? Icons.star
                            : (index < _averageRating
                                ? Icons.star_half
                                : Icons.star_border),
                        color: Colors.amber,
                        size: 24,
                      );
                    }),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    "${_ratings.length} ${_ratings.length == 1 ? 'Rating' : 'Ratings'}",
                    style: TextStyle(
                      color: Colors.grey[600],
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRatingItem(PassengerRating rating) {
    // Try to get the driver name if available
    final driverName = rating.driver?.user != null
        ? "${rating.driver!.user!.firstName} ${rating.driver!.user!.lastName}"
        : "Anonymous Driver";

    final hasDriverDetails = rating.driver?.user != null;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.05),
            blurRadius: 5,
            spreadRadius: 1,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor: hasDriverDetails
                    ? AppTheme.primaryOrange.withOpacity(0.2)
                    : Colors.grey[200],
                child: hasDriverDetails
                    ? Text(
                        rating.driver!.user!.firstName.substring(0, 1),
                        style: const TextStyle(
                          color: AppTheme.primaryOrange,
                          fontWeight: FontWeight.bold,
                        ),
                      )
                    : const Icon(Icons.directions_car, color: Colors.grey),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      driverName,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      DateFormat.yMMMd().format(rating.createdAt),
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 12,
                      ),
                    ),
                    if (hasDriverDetails &&
                        rating.driver!.licenseNumber.isNotEmpty)
                      Text(
                        "License: ${rating.driver!.licenseNumber}",
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 12,
                        ),
                      ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: _getRatingColor(rating.ratingValue.toDouble())
                      .withOpacity(0.1),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.star,
                      size: 16,
                      color: _getRatingColor(rating.ratingValue.toDouble()),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      rating.ratingValue.toString(),
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: _getRatingColor(rating.ratingValue.toDouble()),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (rating.comment.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey[50],
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: Colors.grey[200]!,
                ),
              ),
              child: Text(
                rating.comment,
                style: const TextStyle(
                  fontSize: 14,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Color _getRatingColor(double rating) {
    if (rating >= 4.5) return Colors.green;
    if (rating >= 3.5) return Colors.lightGreen;
    if (rating >= 2.5) return Colors.amber;
    if (rating >= 1.5) return Colors.orange;
    return Colors.red;
  }
}
