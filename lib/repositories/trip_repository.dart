import 'package:flutter/foundation.dart';
import 'package:gomate/models/models.dart';
import 'package:gomate/config/supabase_client.dart';
import 'package:intl/intl.dart';

class TripRepository {
  /// Check if a similar trip exists
  Future<bool> isDuplicateTrip({
    required int driverId,
    required String origin,
    required String destination,
    required DateTime departure,
    required String startTime,
  }) async {
    try {
      final response = await supabase
          .from('trip')
          .select()
          .eq('driver_id', driverId)
          .eq('origin', origin)
          .eq('destination', destination)
          .eq('departure', departure.toIso8601String())
          .eq('start_time', startTime);

      return (response as List).isNotEmpty;
    } catch (e) {
      return false;
    }
  }

  Future<Trip?> createTrip({
    required int driverId,
    required int vehicleId,
    required String origin,
    required String destination,
    required DateTime departure,
    required DateTime startTime,
    required int amount,
    required String originLat,
    required String originLgt,
    required String destinationLat,
    required String destinationLgt,
  }) async {
    try {
      // Format start_time as 'HH:mm:ss'
      final timeStr = DateFormat('HH:mm:ss').format(startTime);

      // Check for duplicate trip
      final isDuplicate = await isDuplicateTrip(
        driverId: driverId,
        origin: origin,
        destination: destination,
        departure: departure,
        startTime: timeStr,
      );

      if (isDuplicate) {
        throw 'A similar trip already exists for this date and time';
      }

      final response = await supabase
          .from('trip')
          .insert({
            'driver_id': driverId,
            'vehicle_id': vehicleId,
            'origin': origin,
            'destination': destination,
            'departure': departure.toIso8601String(),
            'start_time': timeStr,
            'amount': amount,
            'origin_lat': originLat,
            'origin_lgt': originLgt,
            'destination_lat': destinationLat,
            'destination_lgt': destinationLgt,
            'created_at': DateTime.now().toIso8601String(),
          })
          .select()
          .single();

      return Trip.fromJson(response);
    } catch (e) {
      if (e is String) {
        rethrow;
      }
      throw 'Failed to create trip';
    }
  }

  Future<List<Trip>> getDriverTrips(int driverId) async {
    try {
      // First, mark expired trips (departure date in past and not started)
      await _markExpiredTrips(driverId);

      final response = await supabase
          .from('trip')
          .select()
          .eq('driver_id', driverId)
          .order('created_at', ascending: false);

      return (response as List).map((trip) => Trip.fromJson(trip)).toList();
    } catch (e) {
      if (kDebugMode) {
        print("Error Fetching Trips:: $e");
      }
      return [];
    }
  }

  /// Mark trips as expired if their departure date has passed and they haven't been started
  Future<void> _markExpiredTrips(int driverId) async {
    try {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);

      // Find trips that:
      // 1. Belong to this driver
      // 2. Are not already completed or expired
      // We'll filter for null started_at and past dates in the application code
      final trips = await supabase
          .from('trip')
          .select('id, departure, started_at, trip_status')
          .eq('driver_id', driverId)
          .neq('trip_status', 'completed')
          .neq('trip_status', 'expired');

      for (final trip in trips) {
        // Check if trip hasn't been started (started_at is null)
        if (trip['started_at'] != null) continue;

        final departure = DateTime.parse(trip['departure']);
        final departureDate = DateTime(
          departure.year,
          departure.month,
          departure.day,
        );

        // If departure date is in the past, mark as expired
        if (departureDate.isBefore(today)) {
          await supabase
              .from('trip')
              .update({'trip_status': 'expired'})
              .eq('id', trip['id']);
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error marking expired trips: $e');
      }
      // Don't throw - this is a background update
    }
  }

  Future<List<Trip>> findAvailableTrips({
    String? originOrDestination,
  }) async {
    try {
      final today = DateTime.now();
      final todayStr = DateFormat('yyyy-MM-dd').format(today);

      const baseQuery = '''
        *,
        driver:driver_id(*,
          user:user_id(*)
        ),
        vehicle:vehicle_id(*)
      ''';

      var query = supabase.from('trip').select(baseQuery);

      // Search by origin/destination if provided
      if (originOrDestination != null) {
        query = query.ilike('origin', '%$originOrDestination%');
      }

      // Only get trips that depart today or in the future
      final firstQuery = query
          .gte('departure', todayStr)
          .not('trip_status', 'eq', 'completed');

      var response = await firstQuery.order('departure', ascending: true);
      if (response.isEmpty && originOrDestination != null) {
        response = await supabase
            .from('trip')
            .select(baseQuery)
            .ilike('destination', '%$originOrDestination%')
            .gte('departure', todayStr)
            .not('trip_status', 'eq', 'completed')
            .order('departure', ascending: true);
      }

      return (response as List).map((trip) => Trip.fromJson(trip)).toList();
    } catch (e) {
      if (kDebugMode) {
        print('Error fetching trips: $e');
      }
      return [];
    }
  }

  Future<List<Trip>> findNearbyTrips({
    required double latitude,
    required double longitude,
    int limit = 20,
  }) async {
    try {
      final today = DateTime.now();
      final todayStr = DateFormat('yyyy-MM-dd').format(today);

      const baseQuery = '''
        *,
        driver:driver_id(
          id,
          user_id,
          license_number,
          rating,
          user:user_id(
            first_name,
            last_name,
            phone_number
          )
        ),
        vehicle:vehicle_id(
          id,
          vehicle_name,
          vehicle_reg_no,
          vehicle_picture
        )
      ''';

      final response = await supabase
          .from('trip')
          .select(baseQuery)
          .gte('departure', todayStr)
          .not('origin_lat', 'is', null)
          .not('origin_lgt', 'is', null)
          .order(
              'point(origin_lgt, origin_lat) <-> point($longitude, $latitude)')
          .limit(limit);

      return (response as List).map((trip) => Trip.fromJson(trip)).toList();
    } catch (e) {
      return [];
    }
  }

  Future<List<Trip>> getUserActivity({required int passengerId}) async {
    try {
      const baseQuery = '''
        *,
        driver:driver_id(
          id,
          user_id,
          license_number,
          rating,
          user:user_id(
            first_name,
            last_name,
            phone_number
          )
        ),
        vehicle:vehicle_id(
          id,
          vehicle_name,
          vehicle_reg_no,
          vehicle_picture
        )
      ''';

      final response = await supabase
          .from('trip')
          .select(baseQuery)
          .eq('passenger_id', passengerId)
          .not('end_time', 'eq', null)
          .order('departure', ascending: true);
      return (response as List).map((trip) => Trip.fromJson(trip)).toList();
    } catch (e) {
      if (kDebugMode) {
        print('Error fetching trips: $e');
      }
      return [];
    }
  }

  // get trip passengers by trip id
  Future<List<TripPassenger>> getTripPassengers(int tripId) async {
    try {
      final response = await supabase
          .from('trip_passenger')
          .select('*, passenger:passenger_id(*, user:user_id(*))')
          .eq('trip_id', tripId)
          .order('created_at', ascending: true);

      return (response as List)
          .map((passenger) => TripPassenger.fromJson(passenger))
          .toList();
    } catch (e) {
      if (kDebugMode) {
        print('Error fetching trip passengers: $e');
      }
      return [];
    }
  }

  Future<void> updateTrip({
    required int id,
    required String origin,
    required String destination,
    required DateTime departure,
    required DateTime startTime,
    required int amount,
  }) async {
    try {
      final timeStr = DateFormat('HH:mm:ss').format(startTime);

      await supabase.from('trip').update({
        'origin': origin,
        'destination': destination,
        'departure': departure.toIso8601String(),
        'start_time': timeStr,
        'amount': amount,
      }).eq('id', id);
    } catch (e) {
      throw 'Failed to update trip';
    }
  }

  /// Start a trip
  Future<void> startTrip(int tripId) async {
    try {
      await supabase.from('trip').update({
        'trip_status': 'in_progress',
        'started_at': DateTime.now().toIso8601String(),
      }).eq('id', tripId);
    } catch (e) {
      throw Exception("Failed to start trip: $e");
    }
  }

  Future<Trip> endTrip(int tripId) async {
    try {
      // First get the current trip to calculate duration
      final currentTrip =
          await supabase.from('trip').select().eq('id', tripId).single();

      final startTime = DateTime.parse(currentTrip['started_at']);
      final endTime = DateTime.now();
      final durationMinutes = endTime.difference(startTime).inMinutes;

      // Update trip with end time and duration
      final response = await supabase
          .from('trip')
          .update({
            'trip_status': 'completed',
            'payment_status': 'pending',
            'ended_at': endTime.toIso8601String(),
            'duration_minutes': durationMinutes,
          })
          .eq('id', tripId)
          .select()
          .single();

      return Trip.fromJson(response);
    } catch (e) {
      debugPrint('Error ending trip: $e');
      throw Exception('Failed to end trip: $e');
    }
  }

  Future<Trip> getTripById(int tripId) async {
    try {
      final response = await supabase
          .from('trip')
          .select(
              '*, driver:driver_id(*, user:user_id(*)), vehicle:vehicle_id(*)')
          .eq('id', tripId)
          .single();

      return Trip.fromJson(response);
    } catch (e) {
      debugPrint('Error getting trip by ID: $e');
      throw Exception('Failed to get trip: $e');
    }
  }
}
