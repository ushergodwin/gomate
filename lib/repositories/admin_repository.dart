import 'package:gomate/config/supabase_client.dart';
import 'package:gomate/models/models.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'package:path/path.dart' as path;

class AdminRepository {
  static const String _tableName = 'profiles';

  Future<Admin?> signIn(String email, String password) async {
    try {
      final response = await supabase.auth.signInWithPassword(
        email: email,
        password: password,
      );

      if (response.user == null) {
        throw Exception('Authentication failed');
      }

      // Fetch admin profile using auth_id
      final profiles = await supabase
          .from(_tableName)
          .select()
          .eq('auth_id', response.user!.id)
          .eq('role', 'admin');

      if (profiles.isEmpty) {
        await supabase.auth.signOut(); // Sign out if not admin
        throw Exception('Not authorized as admin');
      }

      final admin = Admin.fromJson(profiles.first);
      await updateLastSignIn(admin.id); // Update last sign in
      return admin;
    } catch (e) {
      debugPrint('Admin sign in error: $e');
      rethrow;
    }
  }

  Future<void> signOut() async {
    try {
      await supabase.auth.signOut();
    } catch (e) {
      debugPrint('Admin sign out error: $e');
      rethrow;
    }
  }

  Future<Admin?> getCurrentAdmin() async {
    try {
      final user = supabase.auth.currentUser;
      if (user == null) return null;

      final profiles = await supabase
          .from(_tableName)
          .select()
          .eq('auth_id', user.id)
          .eq('role', 'admin');

      if (profiles.isEmpty) return null;

      return Admin.fromJson(profiles.first);
    } catch (e) {
      debugPrint('Get current admin error: $e');
      return null;
    }
  }

  Future<List<Admin>> getAllAdmins() async {
    try {
      final response = await supabase.from(_tableName).select('''
            *,
            auth_user:auth_id (
              email
            )
          ''').eq('role', 'admin').order('created_at');

      return response.map((json) => Admin.fromJson(json)).toList();
    } catch (e) {
      debugPrint('Get all admins error: $e');
      rethrow;
    }
  }

  Future<void> updateLastSignIn(int id) async {
    try {
      await supabase.from(_tableName).update({
        'last_sign_in': DateTime.now().toIso8601String(),
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('id', id);
    } catch (e) {
      debugPrint('Update last sign in error: $e');
      rethrow;
    }
  }

  /// Get all users
  Future<List<User>> getAllUsers() async {
    try {
      final response = await supabase.from('user').select('''
            *,
            driver:driver!user_id(*)
          ''').order('created_at');
      return (response as List).map((user) => User.fromJson(user)).toList();
    } catch (e) {
      throw Exception("Failed to fetch users: $e");
    }
  }

  /// Get all vehicles
  Future<List<DriverVehicle>> getAllVehicles() async {
    try {
      final response = await supabase.from('driver_vehicle').select('''
            *,
            driver:driver_id(
              id,
              license_number,
              user_id,
              created_at,
              user:user_id(
                id,
                first_name,
                last_name,
                phone_number,
                email,
                dob,
                nin,
                is_admin,
                created_at
              )
            )
          ''').order('created_at');
      return (response as List)
          .map((vehicle) => DriverVehicle.fromJson(vehicle))
          .toList();
    } catch (e) {
      throw Exception("Failed to fetch vehicles: $e");
    }
  }

  /// Get all trips
  Future<List<Trip>> getAllTrips() async {
    try {
      final response = await supabase.from('trip').select('''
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
              )
            ),
            vehicle:vehicle_id(
              id,
              vehicle_name,
              vehicle_reg_no,
              vehicle_picture
            )
          ''').order('created_at');
      return (response as List).map((trip) => Trip.fromJson(trip)).toList();
    } catch (e) {
      throw Exception("Failed to fetch trips: $e");
    }
  }

  /// Create a vehicle on behalf of a driver
  Future<DriverVehicle> createVehicle({
    required int driverId,
    required String vehicleName,
    required String vehicleRegNo,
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
            'vehicle_name': vehicleName,
            'vehicle_reg_no': vehicleRegNo,
            'vehicle_picture': pictureUrl,
            'created_at': DateTime.now().toIso8601String(),
          })
          .select()
          .single();

      return DriverVehicle.fromJson(vehicle);
    } catch (e) {
      throw Exception("Failed to create vehicle: $e");
    }
  }

  /// Update a vehicle
  Future<DriverVehicle> updateVehicle({
    required int vehicleId,
    required int driverId,
    required String vehicleName,
    required String vehicleRegNo,
    XFile? vehiclePicture,
  }) async {
    try {
      String? pictureUrl;

      if (vehiclePicture != null) {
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
          await supabase.storage
              .from('vehicle-pictures')
              .upload(fileName, file);
        }

        pictureUrl =
            supabase.storage.from('vehicle-pictures').getPublicUrl(fileName);
      }

      // Update vehicle record
      final vehicle = await supabase
          .from('driver_vehicle')
          .update({
            'driver_id': driverId,
            'vehicle_name': vehicleName,
            'vehicle_reg_no': vehicleRegNo,
            if (pictureUrl != null) 'vehicle_picture': pictureUrl,
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('id', vehicleId)
          .select()
          .single();

      return DriverVehicle.fromJson(vehicle);
    } catch (e) {
      throw Exception("Failed to update vehicle: $e");
    }
  }

  /// Delete a vehicle
  Future<void> deleteVehicle(int vehicleId) async {
    try {
      await supabase.from('driver_vehicle').delete().eq('id', vehicleId);
    } catch (e) {
      throw Exception("Failed to delete vehicle: $e");
    }
  }

  /// Delete a user
  Future<void> deleteUser(int userId) async {
    try {
      await supabase.from('user').delete().eq('id', userId);
    } catch (e) {
      throw Exception("Failed to delete user: $e");
    }
  }

  /// Delete a trip
  Future<void> deleteTrip(int tripId) async {
    try {
      await supabase.from('trip').delete().eq('id', tripId);
    } catch (e) {
      throw Exception("Failed to delete trip: $e");
    }
  }

  /// Update a user
  Future<void> updateUser(User user) async {
    try {
      await supabase.from('user').update(user.toJson()).eq('id', user.id);
    } catch (e) {
      throw Exception("Failed to update user: $e");
    }
  }

  /// Update a trip
  Future<void> updateTrip(Trip trip) async {
    try {
      await supabase.from('trip').update(trip.toJson()).eq('id', trip.id);
    } catch (e) {
      throw Exception("Failed to update trip: $e");
    }
  }
}
