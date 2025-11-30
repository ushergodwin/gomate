import "package:flutter/foundation.dart";
import "package:gomate/config/supabase_client.dart";
import "package:gomate/models/models.dart";

class AuthRepository {
  AuthRepository();

  Future<bool> register({
    required User user,
    required UserRole role,
    String? licenseNumber, // Required for driver role
  }) async {
    try {
      // Validate driver registration requires license number
      if (role == UserRole.driver && (licenseNumber == null || licenseNumber.isEmpty)) {
        throw 'License number is required for driver registration';
      }

      // first create address
      final addressResponse = await supabase.from("address").insert({
        "parish": "",
        "sub_county": "",
        "county": "",
        "district": "Kampala",
        "country": "Uganda",
        "created_at": DateTime.now().toIso8601String(),
      }).select();

      if (addressResponse.isEmpty) {
        throw 'Failed to create address';
      }

      final response = await supabase.from("user").insert({
        "first_name": user.firstName,
        "last_name": user.lastName,
        "dob": user.dob.toIso8601String(),
        "email": user.email,
        "phone_number": user.phoneNumber,
        "nin": user.nin,
        "user_address_id": addressResponse.first['id'],
        "created_at": DateTime.now().toIso8601String(),
      }).select();

      if (response.isEmpty) {
        throw 'Failed to create user';
      }

      final userId = response.first['id'] as int;

      // Create user as driver OR passenger (mutually exclusive)
      if (role == UserRole.driver) {
        await supabase.from("driver").insert({
          "user_id": userId,
          "license_number": licenseNumber,
          "created_at": DateTime.now().toIso8601String(),
        });
      } else {
        // Create as passenger
        await supabase.from("passenger").insert({
          "user_id": userId,
          "rating": 3,
          "created_at": DateTime.now().toIso8601String(),
        });
      }

      return true;
    } catch (e) {
      if (kDebugMode) {
        print("Error Registering: $e");
      }
      return false;
    }
  }

  Future<bool> verifyPhoneExists(String phoneNumber) async {
    try {
      final response =
          await supabase.from('user').select().eq('phone_number', phoneNumber);

      return response.isNotEmpty;
    } catch (e) {
      if (kDebugMode) {
        print("Error in verifyPhoneExists: $e");
      }
      return false;
    }
  }

  Future<bool> verifyEmailExists(String email) async {
    try {
      final response = await supabase.from('user').select().eq('email', email);
      return response.isNotEmpty;
    } catch (e) {
      return false;
    }
  }

  Future<User?> getUserByPhone(String phone) async {
    try {
      // First try exact match with cleaned phone number
      final response = await supabase
          .from('user')
          .select('*, driver(*), passenger(*)')
          .eq('phone_number', phone);

      if (response.isNotEmpty) {
        final user = response.first;
        final driver = (user['driver'] as List).isNotEmpty
            ? Driver.fromJson(user['driver'][0])
            : null;

        final passenger = (user['passenger'] as List).isNotEmpty
            ? Passenger.fromJson(user['passenger'][0])
            : null;

        final completeUser = User(
          id: user['id'],
          firstName: user['first_name'],
          lastName: user['last_name'],
          email: user['email'],
          phoneNumber: user['phone_number'],
          dob: DateTime.parse(user['dob']),
          nin: user['nin'],
          isAdmin: user['is_admin'],
          createdAt: user['created_at'],
          userAddressId: user['user_address_id'],
          driver: driver,
          passenger: passenger,
        );
        return completeUser;
      }

      return null;
    } catch (e) {
      if (kDebugMode) {
        print("❌ ERROR in getUserByPhone: $e");
      }
      return null;
    }
  }

  Future<bool> createUser({
    required String firstName,
    required String lastName,
    required String email,
    required String phoneNumber,
    required DateTime dob,
    required String nin,
    required UserRole role,
    String? licenseNumber, // Required for driver role
  }) async {
    try {
      final user = User(
        id: 0, // Will be set by database
        firstName: firstName,
        lastName: lastName,
        dob: dob,
        email: email,
        phoneNumber: phoneNumber,
        nin: nin,
      );

      return await register(
        user: user,
        role: role,
        licenseNumber: licenseNumber,
      );
    } catch (e) {
      if (kDebugMode) {
        print("Error creating user: $e");
      }
      return false;
    }
  }

  Future<Driver?> getDriver(int userId) async {
    try {
      var response =
          await supabase.from('driver').select().eq('user_id', userId);
      return response.isNotEmpty ? Driver.fromJson(response.first) : null;
    } catch (e) {
      return null;
    }
  }

  Future<Passenger?> getPassenger(int userId) async {
    try {
      final response =
          await supabase.from('passenger').select().eq('user_id', userId).maybeSingle();
      
      if (response == null) {
        return null; // User is not a passenger (could be a driver or no role)
      }
      
      return Passenger.fromJson(response);
    } catch (e) {
      if (kDebugMode) {
        print('Error getting passenger: $e');
      }
      return null;
    }
  }

  Future<Object> updateUser(User user) async {
    try {
      final response = await supabase
          .from("user")
          .update({
            "first_name": user.firstName,
            "last_name": user.lastName,
            "phone_number": user.phoneNumber,
            "nin": user.nin,
            "dob": user.dob.toIso8601String(),
          })
          .eq("id", user.id)
          .select();

      return response.first;
    } catch (e) {
      if (kDebugMode) {
        print("Error updating user: $e");
      }
      return false; // Update failed
    }
  }

  Future<Address?> getAddressByUserId(int addressId) async {
    try {
      final response =
          await supabase.from("address").select().eq("id", addressId).single();

      return Address.fromJson(response);
    } catch (e) {
      if (kDebugMode) {
        print('Error Address: $e');
      }
      return null; // Handle error appropriately
    }
  }

  Future<bool> updateAddress(int addressId, Address address) async {
    try {
      final response = await supabase
          .from("address")
          .update({
            "parish": address.parish,
            "sub_county": address.subCounty,
            "county": address.county,
            "district": address.district,
            "country": address.country,
            "created_at": DateTime.now().toIso8601String(),
          })
          .eq("id", addressId)
          .select();

      return response.isNotEmpty; // Check for errors
    } catch (e) {
      return false; // Handle error appropriately
    }
  }

  /// Check if user is a driver
  Future<bool> isDriver(int userId) async {
    try {
      final response =
          await supabase.from('driver').select().eq('user_id', userId);
      return response.isNotEmpty;
    } catch (e) {
      return false;
    }
  }

  /// Check if user is a driver
  Future<bool> isPassenger(int userId) async {
    try {
      final response =
          await supabase.from('passenger').select().eq('user_id', userId);
      return response.isNotEmpty;
    } catch (e) {
      return false;
    }
  }

  /// Get the average rating for a driver by driver ID
  Future<double> getDriverAverageRating(int driverId) async {
    try {
      final response = await supabase
          .from('driver_rating')
          .select('rating_value')
          .eq('driver_id', driverId);

      if (response.isNotEmpty) {
        final avgRating = response
                .map((e) => (e['rating_value'] as num).clamp(0, 5))
                .reduce((a, b) => a + b) /
            response.length;

        final cappedAvgRating = avgRating.clamp(0, 5);

        return cappedAvgRating.toDouble();
      } else {
        return 3.0;
      }
    } catch (e) {
      if (kDebugMode) {
        print("Error fetching average rating: $e");
      }
      return 3.0; // Handle error appropriately
    }
  }

  /// Get the average rating for a passenger by passenger ID
  Future<double> getPassengerAverageRating(int passengerId) async {
    try {
      final response = await supabase
          .from('passenger_rating')
          .select('rating_value')
          .eq('passenger_id', passengerId);

      if (response.isNotEmpty) {
        final avgRating = response
                .map((e) => (e['rating_value'] as num).clamp(0, 5))
                .reduce((a, b) => a + b) /
            response.length;

        final cappedAvgRating = avgRating.clamp(0, 5);

        return cappedAvgRating.toDouble();
      } else {
        return 3.0; // Default rating if no ratings exist
      }
    } catch (e) {
      if (kDebugMode) {
        print("Error fetching average rating: $e");
      }
      return 3.0; // Handle error appropriately
    }
  }
}
