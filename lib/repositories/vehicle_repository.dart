import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:gomate/models/models.dart';
import 'package:gomate/config/supabase_client.dart';
import 'package:path/path.dart' as path;
import 'package:image_picker/image_picker.dart';

class VehicleRepository {
  /// Create a new vehicle
  Future<DriverVehicle?> createVehicle({
    required int driverId,
    required String vehicleRegNo,
    required String vehicleName,
    required XFile vehiclePicture,
  }) async {
    try {
      // Upload vehicle picture to Supabase Storage
      final fileExt = path.extension(vehiclePicture.path);
      final fileName =
          'vehicle_${DateTime.now().millisecondsSinceEpoch}$fileExt';

      // Handle file upload based on platform
      if (kIsWeb) {
        final bytes = await vehiclePicture.readAsBytes();
        await supabase.storage
            .from('vehicle-pictures')
            .uploadBinary(fileName, bytes);
      } else {
        final file = File(vehiclePicture.path);
        await supabase.storage.from('vehicle-pictures').upload(fileName, file);
      }

      final pictureUrl =
          supabase.storage.from('vehicle-pictures').getPublicUrl(fileName);

      // Create vehicle record
      final vehicle = await supabase
          .from('driver_vehicle')
          .insert({
            'driver_id': driverId,
            'vehicle_reg_no': vehicleRegNo,
            'vehicle_name': vehicleName,
            'vehicle_picture': pictureUrl,
            'created_at': DateTime.now().toIso8601String(),
          })
          .select()
          .single();

      return DriverVehicle.fromJson(vehicle);
    } catch (e) {
      rethrow;
    }
  }

  /// Get vehicles by driver ID
  Future<List<DriverVehicle>> getVehiclesByDriverId(int driverId) async {
    try {
      final response = await supabase
          .from('driver_vehicle')
          .select()
          .eq('driver_id', driverId)
          .order('created_at', ascending: false);

      return (response as List)
          .map((vehicle) => DriverVehicle.fromJson(vehicle))
          .toList();
    } catch (e) {
      return [];
    }
  }

  Future<void> updateVehicle(DriverVehicle vehicle) async {
    try {
      await supabase
          .from('driver_vehicle')
          .update(vehicle.toJson())
          .eq('id', vehicle.id);
    } catch (e) {
      throw Exception("Failed to update vehicle: $e");
    }
  }

  Future<void> uploadVehiclePicture(
      String fileName, XFile vehiclePicture) async {
    try {
      // Handle file upload based on platform
      if (kIsWeb) {
        final bytes = await vehiclePicture.readAsBytes();
        await supabase.storage
            .from('vehicle-pictures')
            .uploadBinary(fileName, bytes);
      } else {
        final file = File(vehiclePicture.path);
        await supabase.storage.from('vehicle-pictures').upload(fileName, file);
      }
    } catch (e) {
      throw Exception("Failed to upload vehicle picture: $e");
    }
  }

  String getPublicUrl(String fileName) {
    return supabase.storage.from('vehicle-pictures').getPublicUrl(fileName);
  }
}
