import 'package:flutter/foundation.dart';
import 'package:gomate/models/models.dart';
import 'package:gomate/config/supabase_client.dart';

class PassengerRatingRepository {
  Future<PassengerRating?> submitRating({
    required int passengerId,
    required int driverId,
    required int ratingValue,
    String comment = '',
  }) async {
    try {
      // Check for existing rating
      final existingRatingResponse = await supabase
          .from('passenger_rating')
          .select()
          .eq('passenger_id', passengerId)
          .eq('driver_id', driverId)
          .select();

      if (existingRatingResponse.isNotEmpty) {
        // Update existing rating
        final existingRating =
            PassengerRating.fromJson(existingRatingResponse.first);
        final updatedResponse = await supabase.from('passenger_rating').update({
          'rating_value': ratingValue,
          'comment': comment,
        }).eq('id', existingRating.id);

        return PassengerRating.fromJson(updatedResponse.data);
      } else {
        // Create new rating
        final response = await supabase.from('passenger_rating').insert({
          'passenger_id': passengerId,
          'driver_id': driverId,
          'rating_value': ratingValue,
          'comment': comment,
          'created_at': DateTime.now().toIso8601String(),
        }).select();
        return PassengerRating.fromJson(response.first);
      }
    } catch (e) {
      // Handle error
      if (kDebugMode) {
        print("Error Passenger Rating: $e");
      }
      return null;
    }
  }

  // Get all ratings for a passenger with related driver details
  Future<List<PassengerRating>> getPassengerRatings(int passengerId) async {
    try {
      final response = await supabase
          .from('passenger_rating')
          .select('*, driver:driver_id(*, user:user_id(*))')
          .eq('passenger_id', passengerId)
          .order('created_at', ascending: false);

      return (response as List)
          .map((json) => PassengerRating.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (e) {
      if (kDebugMode) {
        print("Error fetching passenger ratings: $e");
      }
      return [];
    }
  }
}
