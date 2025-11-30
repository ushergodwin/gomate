import 'package:flutter/foundation.dart';
import 'package:gomate/models/models.dart';
import 'package:gomate/config/supabase_client.dart';

class DriverRatingRepository {
  Future<DriverRating?> submitRating({
    required int driverId,
    required int passengerId,
    required double ratingValue,
    String comment = '',
  }) async {
    try {
      // Check for existing rating
      final existingRatingResponse = await supabase
          .from('driver_rating')
          .select()
          .eq('driver_id', driverId)
          .eq('passenger_id', passengerId)
          .select();

      if (existingRatingResponse.isNotEmpty) {
        // Update existing rating
        final existingRating =
            DriverRating.fromJson(existingRatingResponse.first);
        final updatedResponse = await supabase.from('driver_rating').update({
          'rating_value': ratingValue,
          'comment': comment,
        }).eq('id', existingRating.id);

        return DriverRating.fromJson(updatedResponse.data);
      } else {
        // Create new rating
        final response = await supabase.from('driver_ratings').insert({
          'driver_id': driverId,
          'passenger_id': passengerId,
          'rating_value': ratingValue,
          'comment': comment,
          'created_at': DateTime.now().toIso8601String(),
        }).select();
        return DriverRating.fromJson(response.first);
      }
    } catch (e) {
      // Handle error
      if (kDebugMode) {
        print("Error Driver Rating: $e");
      }
      return null;
    }
  }

  // Get all ratings for a driver with related passenger and user details
  Future<List<DriverRating>> getDriverRatings(int driverId) async {
    try {
      final response = await supabase
          .from('driver_rating')
          .select('*, passenger:passenger_id(*, user:user_id(*))')
          .eq('driver_id', driverId)
          .order('created_at', ascending: false);

      return (response as List)
          .map((json) => DriverRating.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (e) {
      if (kDebugMode) {
        print("Error fetching driver ratings: $e");
      }
      return [];
    }
  }
}
