import 'package:gomate/models/models.dart';
import 'package:gomate/config/supabase_client.dart';

class DriverRepository {
  /// Create a new driver
  Future<Driver?> createDriver({
    required int userId,
    required String licenseNumber,
  }) async {
    try {
      final response = await supabase
          .from('driver')
          .insert({
            'user_id': userId,
            'license_number': licenseNumber,
            'created_at': DateTime.now().toIso8601String(),
          })
          .select()
          .single();

      return Driver.fromJson(response);
    } catch (e) {
      rethrow;
    }
  }

  /// Get driver by user ID
  Future<Driver?> getDriverByUserId(int userId) async {
    try {
      final response =
          await supabase.from('driver').select().eq('user_id', userId).single();
      return Driver.fromJson(response);
    } catch (e) {
      return null;
    }
  }
}
