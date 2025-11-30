import 'package:flutter/foundation.dart';
import 'package:gomate/models/models.dart';
import 'package:gomate/config/supabase_client.dart';

class TripPairRepository {
  /// Create a new trip pair request
  Future<TripPair> createPairRequest({
    required int tripId,
    required int passengerId,
    required int driverId,
    required String paymentMethod,
  }) async {
    try {
      final response = await supabase
          .from('trip_pair')
          .insert({
            'trip_id': tripId,
            'passenger_id': passengerId,
            'driver_id': driverId,
            'pair_status': 'pending',
            'payment_method': paymentMethod,
            'action_at': DateTime.now().toIso8601String(),
          })
          .select()
          .single();

      return TripPair.fromJson(response);
    } catch (e) {
      if (kDebugMode) {
        print('Failed to create pair request: $e');
      }
      throw 'Failed to create pair request: $e';
    }
  }

  /// Get all pair requests for a driver
  Future<List<TripPair>> getDriverPairRequests(int driverId) async {
    try {
      final response = await supabase.from('trip_pair').select('''
            *,
            passenger:passenger_id(
              *,
              user:user_id(*)
            ),
            trip:trip_id(*)
          ''').eq('driver_id', driverId).order('created_at', ascending: false);
      return (response as List).map((pair) => TripPair.fromJson(pair)).toList();
    } catch (e) {
      if (kDebugMode) {
        print("Driver Requests Error: $e");
      }
      return [];
    }
  }

  /// Get all pair requests for a passenger
  Future<List<TripPair>> getPassengerPairRequests(int passengerId,
      {List<String> statusFilter = const ['pending']}) async {
    try {
      final response = await supabase
          .from('trip_pair')
          .select('''
            *,
            driver:driver_id(
              id,
              license_number,
              user_id,
              user:user_id(
                id,
                first_name,
                last_name,
                phone_number
              ),
              rating
            ),
            trip:trip_id(*)
          ''')
          .eq('passenger_id', passengerId)
          .inFilter('pair_status', statusFilter)
          .order('created_at', ascending: false);
      return (response as List).map((pair) => TripPair.fromJson(pair)).toList();
    } catch (e) {
      if (kDebugMode) {
        print("Pair requests Error: $e");
      }
      return [];
    }
  }

  /// Update pair request status
  Future<TripPair> updatePairStatus({
    required int pairId,
    required String status,
  }) async {
    try {
      final response = await supabase
          .from('trip_pair')
          .update({
            'pair_status': status,
            'action_at': DateTime.now().toIso8601String(),
          })
          .eq('id', pairId)
          .select()
          .single();

      // add passanger to trip_passengers

      return TripPair.fromJson(response);
    } catch (e) {
      throw 'Failed to update pair status: $e';
    }
  }

  /// Check if passenger has already paired with this trip
  Future<TripPair?> getExistingPairRequest({
    required int tripId,
    required int passengerId,
  }) async {
    try {
      final response = await supabase
          .from('trip_pair')
          .select()
          .eq('trip_id', tripId)
          .eq('passenger_id', passengerId)
          .single();

      return TripPair.fromJson(response);
    } catch (e) {
      return null;
    }
  }

  /// accept passenger pair request
  Future<TripPair> acceptPairRequest({
    required int pairId,
    required int tripId,
    required int passangerId,
  }) async {
    try {
      // add passanger to trip_passengers
      await supabase.from('trip_passenger').insert({
        'trip_id': tripId,
        'passenger_id': passangerId,
        'created_at': DateTime.now().toIso8601String(),
      }).select();

      final response = await supabase
          .from('trip_pair')
          .update({
            'pair_status': 'paired',
            'action_at': DateTime.now().toIso8601String(),
          })
          .eq('id', pairId)
          .select()
          .single();

      return TripPair.fromJson(response);
    } catch (e) {
      throw 'Failed to update pair status: $e';
    }
  }

  Future<void> submitPassengerRating(PassengerRating passengerRating) async {
    try {
      final existingRatingResponse = await supabase
          .from('passenger_rating')
          .select()
          .eq('passenger_id', passengerRating.passengerId)
          .eq('driver_id', passengerRating.driverId);

      if (existingRatingResponse.isNotEmpty) {
        // Update existing rating
        await supabase
            .from('passenger_rating')
            .update(passengerRating.toJson())
            .eq('passenger_id', passengerRating.passengerId)
            .eq('driver_id', passengerRating.driverId);
      } else {
        // Insert new rating
        await supabase
            .from('passenger_rating')
            .insert(passengerRating.toJson());
      }
    } catch (e) {
      if (kDebugMode) {
        print("Error submitting passenger rating: $e");
      }
      throw Exception("Failed to submit passenger rating");
    }
  }

  Future<List<TripPair>> getTripPairs(int tripId) async {
    try {
      final response = await supabase
          .from('trip_pair')
          .select(
              '*, trip:trip_id(*), passenger:passenger_id(*, user:user_id(*))')
          .eq('trip_id', tripId);

      return (response as List)
          .map((json) => TripPair.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (e) {
      debugPrint('Error getting trip pairs: $e');
      throw Exception('Failed to get trip pairs: $e');
    }
  }
}
