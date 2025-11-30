import 'package:flutter/foundation.dart';
import 'package:gomate/models/models.dart';
import 'package:gomate/config/supabase_client.dart';

class ServiceFeeRepository {
  /// Fetch the active service fee configuration
  /// Returns the most recent active configuration, or null if none exists
  Future<ServiceFeeConfig?> fetchServiceFeeConfig() async {
    try {
      final response = await supabase
          .from('service_fee_config')
          .select()
          .eq('is_active', true)
          .order('created_at', ascending: false)
          .limit(1)
          .maybeSingle();

      if (response == null) {
        if (kDebugMode) {
          print('No active service fee config found');
        }
        return null;
      }

      return ServiceFeeConfig.fromJson(response);
    } catch (e) {
      if (kDebugMode) {
        print('Error fetching service fee config: $e');
      }
      return null;
    }
  }

  /// Get service fee config by ID
  Future<ServiceFeeConfig?> getServiceFeeConfigById(int id) async {
    try {
      final response = await supabase
          .from('service_fee_config')
          .select()
          .eq('id', id)
          .single();

      return ServiceFeeConfig.fromJson(response);
    } catch (e) {
      if (kDebugMode) {
        print('Error fetching service fee config by ID: $e');
      }
      return null;
    }
  }

  /// Get all service fee configurations (for admin purposes)
  Future<List<ServiceFeeConfig>> getAllServiceFeeConfigs() async {
    try {
      final response = await supabase
          .from('service_fee_config')
          .select()
          .order('created_at', ascending: false);

      return (response as List)
          .map((json) => ServiceFeeConfig.fromJson(json))
          .toList();
    } catch (e) {
      if (kDebugMode) {
        print('Error fetching all service fee configs: $e');
      }
      return [];
    }
  }
}

