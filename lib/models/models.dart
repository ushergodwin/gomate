class PassengerRating {
  final int id;
  final int passengerId;
  final int driverId;
  final int ratingValue;
  final String comment;
  final DateTime createdAt;
  final Driver? driver;

  PassengerRating({
    required this.id,
    required this.passengerId,
    required this.driverId,
    required this.ratingValue,
    this.comment = '',
    required this.createdAt,
    this.driver,
  });

  factory PassengerRating.fromJson(Map<String, dynamic> json) {
    return PassengerRating(
      id: json['id'],
      passengerId: json['passenger_id'],
      driverId: json['driver_id'],
      ratingValue: json['rating_value'],
      comment: json['comment'] ?? '',
      createdAt: DateTime.parse(json['created_at']),
      driver: json['driver'] != null ? Driver.fromJson(json['driver']) : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'passenger_id': passengerId,
      'driver_id': driverId,
      'rating_value': ratingValue,
      'comment': comment,
      'created_at': createdAt.toIso8601String(),
      'driver': driver?.toJson(),
    };
  }
}

class Trip {
  final int id;
  final int driverId;
  final String origin;
  final double originLat;
  final double originLng;
  final String destination;
  final double destinationLat;
  final double destinationLng;
  final double amount;
  final DateTime departure;
  final String startTime;
  final String tripStatus;
  final String paymentStatus;
  final Driver? driver;
  final DriverVehicle? vehicle;
  final DateTime? startedAt;
  final DateTime? endedAt;
  final int? durationMinutes;
  final DateTime createdAt;

  Trip({
    required this.id,
    required this.driverId,
    required this.origin,
    required this.originLat,
    required this.originLng,
    required this.destination,
    required this.destinationLat,
    required this.destinationLng,
    required this.amount,
    required this.departure,
    required this.startTime,
    required this.tripStatus,
    required this.paymentStatus,
    this.driver,
    this.vehicle,
    this.startedAt,
    this.endedAt,
    this.durationMinutes,
    required this.createdAt,
  });

  factory Trip.fromJson(Map<String, dynamic> json) {
    return Trip(
      id: (json['id'] as num).toInt(),
      driverId:
          json['driver_id'] != null ? (json['driver_id'] as num).toInt() : 0,
      origin: json['origin'] as String,
      originLat: json['origin_lat'] != null
          ? (json['origin_lat'] as num).toDouble()
          : 0.0,
      originLng: json['origin_lng'] != null
          ? (json['origin_lng'] as num).toDouble()
          : 0.0,
      destination: json['destination'] as String,
      destinationLat: json['destination_lat'] != null
          ? (json['destination_lat'] as num).toDouble()
          : 0.0,
      destinationLng: json['destination_lng'] != null
          ? (json['destination_lng'] as num).toDouble()
          : 0.0,
      amount: json['amount'] != null ? (json['amount'] as num).toDouble() : 0.0,
      departure: DateTime.parse(json['departure'] as String),
      startTime: json['start_time'] as String,
      tripStatus: json['trip_status'] as String? ?? 'upcoming',
      paymentStatus: json['payment_status'] as String? ?? 'pending',
      driver: json['driver'] != null
          ? Driver.fromJson(json['driver'] as Map<String, dynamic>)
          : null,
      vehicle: json['vehicle'] != null
          ? DriverVehicle.fromJson(json['vehicle'] as Map<String, dynamic>)
          : null,
      startedAt: json['started_at'] != null
          ? DateTime.parse(json['started_at'] as String)
          : null,
      endedAt: json['ended_at'] != null
          ? DateTime.parse(json['ended_at'] as String)
          : null,
      durationMinutes: json['duration_minutes'] != null
          ? (json['duration_minutes'] as num).toInt()
          : null,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'driver_id': driverId,
      'origin': origin,
      'origin_lat': originLat,
      'origin_lng': originLng,
      'destination': destination,
      'destination_lat': destinationLat,
      'destination_lng': destinationLng,
      'amount': amount,
      'departure': departure.toIso8601String(),
      'start_time': startTime,
      'trip_status': tripStatus,
      'payment_status': paymentStatus,
      'driver': driver?.toJson(),
      'vehicle': vehicle?.toJson(),
      'started_at': startedAt?.toIso8601String(),
      'ended_at': endedAt?.toIso8601String(),
      'duration_minutes': durationMinutes,
      'created_at': createdAt.toIso8601String(),
    };
  }
}

class TripPassenger {
  final int id;
  final int tripId;
  final int passengerId;
  final DateTime createdAt;
  final Passenger? passenger;

  TripPassenger({
    required this.id,
    required this.tripId,
    required this.passengerId,
    required this.createdAt,
    this.passenger,
  });

  factory TripPassenger.fromJson(Map<String, dynamic> json) {
    return TripPassenger(
      id: json['id'] as int,
      tripId: json['trip_id'] as int,
      passengerId: json['passenger_id'] as int,
      createdAt: DateTime.parse(json['created_at']),
      passenger: json['passenger'] != null
          ? Passenger.fromJson(json['passenger'] as Map<String, dynamic>)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'trip_id': tripId,
      'passenger_id': passengerId,
      'created_at': createdAt.toIso8601String(),
      'passenger': passenger?.toJson(),
    };
  }
}

class Payment {
  final int id;
  final int? tripId;
  final int? passengerId;
  final int? walletId;
  final String? paymentId;
  final String status;
  final double amount;
  final String currency;
  final String phoneNumber;
  final DateTime createdAt;
  final String? paymentType; // 'trip' or 'wallet_topup'

  Payment({
    required this.id,
    this.tripId,
    this.passengerId,
    this.walletId,
    this.paymentId,
    required this.status,
    required this.amount,
    required this.currency,
    required this.phoneNumber,
    required this.createdAt,
    this.paymentType,
  });

  factory Payment.fromJson(Map<String, dynamic> json) {
    return Payment(
      id: json['id'] as int,
      tripId: json['trip_id'] != null ? json['trip_id'] as int : null,
      passengerId: json['passenger_id'] != null ? json['passenger_id'] as int : null,
      walletId: json['wallet_id'] != null ? json['wallet_id'] as int : null,
      paymentId:
          json['payment_id'] != null ? json['payment_id'] as String : null,
      status: json['status'] as String,
      amount: (json['amount'] as num).toDouble(),
      currency: json['currency'] as String,
      phoneNumber: json['phone_number'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
      paymentType: json['payment_type'] != null ? json['payment_type'] as String : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'trip_id': tripId,
      'passenger_id': passengerId,
      'wallet_id': walletId,
      'payment_id': paymentId,
      'status': status,
      'amount': amount,
      'currency': currency,
      'phone_number': phoneNumber,
      'created_at': createdAt.toIso8601String(),
      'payment_type': paymentType,
    };
  }
}

class DriverVehicle {
  final int id;
  final String vehicleName;
  final String vehicleRegNo;
  final String? vehiclePicture;
  final Driver? driver;

  DriverVehicle({
    required this.id,
    required this.vehicleName,
    required this.vehicleRegNo,
    this.vehiclePicture,
    this.driver,
  });

  factory DriverVehicle.fromJson(Map<String, dynamic> json) {
    return DriverVehicle(
      id: (json['id'] as num).toInt(),
      vehicleName: json['vehicle_name'] as String? ?? '',
      vehicleRegNo: json['vehicle_reg_no'] as String? ?? '',
      vehiclePicture: json['vehicle_picture'] as String?,
      driver: json['driver'] != null
          ? Driver.fromJson(json['driver'] as Map<String, dynamic>)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'vehicle_name': vehicleName,
      'vehicle_reg_no': vehicleRegNo,
      'vehicle_picture': vehiclePicture,
      'driver': driver?.toJson(),
    };
  }

  DriverVehicle copyWith({
    int? id,
    String? vehicleName,
    String? vehicleRegNo,
    String? vehiclePicture,
    Driver? driver,
  }) {
    return DriverVehicle(
      id: id ?? this.id,
      vehicleName: vehicleName ?? this.vehicleName,
      vehicleRegNo: vehicleRegNo ?? this.vehicleRegNo,
      vehiclePicture: vehiclePicture ?? this.vehiclePicture,
      driver: driver ?? this.driver,
    );
  }
}

class Driver {
  final int id;
  final String licenseNumber;
  final int userId;
  final DateTime? createdAt;
  final int? rating;
  final User? user;

  Driver({
    required this.id,
    required this.licenseNumber,
    required this.userId,
    this.createdAt,
    this.rating,
    this.user,
  });

  factory Driver.fromJson(Map<String, dynamic> json) {
    return Driver(
      id: json['id'] as int,
      licenseNumber: json['license_number'] as String,
      userId: json['user_id'] as int,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : null,
      rating: json['rating'] != null ? (json['rating'] as num).toInt() : null,
      user: json['user'] != null
          ? User.fromJson(json['user'] as Map<String, dynamic>)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'license_number': licenseNumber,
      'user_id': userId,
      'created_at': createdAt?.toIso8601String(),
      'rating': rating,
      'user': user?.toJson(),
    };
  }
}

class DriverRating {
  final int id;
  final int driverId;
  final int passengerId;
  final double ratingValue;
  final String comment;
  final DateTime createdAt;
  final Passenger? passenger;

  DriverRating({
    required this.id,
    required this.driverId,
    required this.passengerId,
    required this.ratingValue,
    this.comment = '',
    required this.createdAt,
    this.passenger,
  });

  factory DriverRating.fromJson(Map<String, dynamic> json) {
    return DriverRating(
      id: json['id'],
      driverId: json['driver_id'],
      passengerId: json['passenger_id'],
      ratingValue: json['rating_value'].toDouble(),
      comment: json['comment'] ?? '',
      createdAt: DateTime.parse(json['created_at']),
      passenger: json['passenger'] != null
          ? Passenger.fromJson(json['passenger'])
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'driver_id': driverId,
      'passenger_id': passengerId,
      'rating_value': ratingValue,
      'comment': comment,
      'created_at': createdAt.toIso8601String(),
      'passenger': passenger?.toJson(),
    };
  }
}

// User Role Enum
enum UserRole {
  driver,
  passenger;

  String get value {
    switch (this) {
      case UserRole.driver:
        return 'driver';
      case UserRole.passenger:
        return 'passenger';
    }
  }

  static UserRole fromString(String value) {
    switch (value.toLowerCase()) {
      case 'driver':
        return UserRole.driver;
      case 'passenger':
        return UserRole.passenger;
      default:
        return UserRole.passenger;
    }
  }
}

class Passenger {
  final int id;
  final int userId;
  final DateTime createdAt;
  final double? rating;
  final User? user;

  Passenger(
      {required this.id,
      required this.userId,
      required this.createdAt,
      this.rating,
      this.user});

  factory Passenger.fromJson(Map<String, dynamic> json) {
    return Passenger(
      id: json['id'],
      userId: json['user_id'],
      createdAt: DateTime.parse(json['created_at']),
      rating: json['rating']?.toDouble(),
      user: json['user'] != null ? User.fromJson(json['user']) : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'created_at': createdAt.toIso8601String(),
      'rating': rating
    };
  }
}

class User {
  final int id;
  final String firstName;
  final String lastName;
  final DateTime dob;
  final String email;
  final String phoneNumber;
  final String? nin;
  final bool isAdmin;
  final String? createdAt;
  final Driver? driver;
  final Passenger? passenger;
  final int? userAddressId;

  String get name => "$firstName $lastName";

  /// Get the user's role (driver or passenger)
  /// A user can only be one role at a time
  UserRole? get role {
    if (driver != null) return UserRole.driver;
    if (passenger != null) return UserRole.passenger;
    return null;
  }

  /// Check if user is a driver
  bool get isDriver => driver != null;

  /// Check if user is a passenger
  bool get isPassenger => passenger != null;

  User({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.phoneNumber,
    required this.dob,
    this.nin,
    this.isAdmin = false,
    this.createdAt,
    this.driver,
    this.passenger,
    this.userAddressId,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
        id: json['id'] as int,
        firstName: json['first_name'] as String,
        lastName: json['last_name'] as String,
        email: json['email'] as String,
        phoneNumber: json['phone_number'] as String,
        dob: json['dob'] != null
            ? DateTime.parse(json['dob'] as String)
            : DateTime.now(),
        nin: json['nin'],
        isAdmin: json['is_admin'] ?? false,
        createdAt: json['created_at'],
        driver: json['driver'] != null ? Driver.fromJson(json['driver']) : null,
        passenger: json['passenger'] != null
            ? Passenger.fromJson(json['passenger'])
            : null,
        userAddressId: json['user_address_id']);
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'first_name': firstName,
        'last_name': lastName,
        'email': email,
        'phone_number': phoneNumber,
        'dob': dob.toIso8601String(),
        'nin': nin,
        'is_admin': isAdmin,
        'user_address_id': userAddressId,
        'driver': driver?.toJson(),
        'passenger': passenger?.toJson(),
      };
}

class Address {
  final int id;
  final String parish;
  final String subCounty;
  final String county;
  final String district;
  final String country;
  final DateTime createdAt;

  Address({
    required this.id,
    required this.parish,
    required this.subCounty,
    required this.county,
    required this.district,
    required this.country,
    required this.createdAt,
  });

  factory Address.fromJson(Map<String, dynamic> json) {
    return Address(
      id: json['id'],
      parish: json['parish'],
      subCounty: json['sub_county'],
      county: json['county'],
      district: json['district'],
      country: json['country'],
      createdAt: DateTime.parse(json['created_at']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'parish': parish,
      'sub_county': subCounty,
      'county': county,
      'district': district,
      'country': country,
      'created_at': createdAt.toIso8601String(),
    };
  }
}

class TripDriver {
  final int id;
  final int userId;
  final String licenseNumber;
  final String firstName;
  final String lastName;
  final String phoneNumber;
  final double? rating;

  TripDriver({
    required this.id,
    required this.userId,
    required this.licenseNumber,
    required this.firstName,
    required this.lastName,
    required this.phoneNumber,
    this.rating,
  });

  factory TripDriver.fromJson(Map<String, dynamic> json) {
    final user = json['user'] as Map<String, dynamic>;

    // Handle numeric fields that might come as strings
    int parseId(dynamic value) {
      if (value is int) return value;
      if (value is String) return int.parse(value);
      if (value is num) return value.toInt();
      throw 'Invalid id value: $value';
    }

    double? parseRating(dynamic value) {
      if (value == null) return null;
      if (value is double) return value;
      if (value is int) return value.toDouble();
      if (value is String) return double.parse(value);
      if (value is num) return value.toDouble();
      throw 'Invalid rating value: $value';
    }

    return TripDriver(
      id: parseId(json['id']),
      userId: parseId(json['user_id']),
      licenseNumber: json['license_number']?.toString() ?? '',
      firstName: user['first_name'] as String,
      lastName: user['last_name'] as String,
      phoneNumber: user['phone_number'] as String,
      rating: parseRating(json['rating']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'license_number': licenseNumber,
      'first_name': firstName,
      'last_name': lastName,
      'phone_number': phoneNumber,
      'rating': rating,
    };
  }
}

class TripPair {
  final int id;
  final int tripId;
  final int driverId;
  final int passengerId;
  final String pairStatus;
  final String paymentMethod;
  final String paymentStatus;
  final DateTime actionAt;
  final Trip? trip;
  final TripDriver? driver;
  final Passenger? passenger;

  TripPair({
    required this.id,
    required this.tripId,
    required this.driverId,
    required this.passengerId,
    required this.pairStatus,
    required this.paymentMethod,
    required this.paymentStatus,
    required this.actionAt,
    this.trip,
    this.driver,
    this.passenger,
  });

  factory TripPair.fromJson(Map<String, dynamic> json) {
    return TripPair(
      id: json['id'] as int,
      tripId: json['trip_id'] as int,
      driverId: json['driver_id'] as int,
      passengerId: json['passenger_id'] as int,
      pairStatus: json['pair_status'] ?? 'pending',
      paymentMethod: json['payment_method'] ?? '',
      paymentStatus: json['payment_status'] ?? 'pending',
      actionAt: json['action_at'] != null
          ? DateTime.parse(json['action_at'] as String)
          : DateTime.now(),
      trip: json['trip'] != null ? Trip.fromJson(json['trip']) : null,
      driver:
          json['driver'] != null ? TripDriver.fromJson(json['driver']) : null,
      passenger: json['passenger'] != null
          ? Passenger.fromJson(json['passenger'])
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'trip_id': tripId,
      'driver_id': driverId,
      'passenger_id': passengerId,
      'pair_status': pairStatus,
      'payment_method': paymentMethod,
      'payment_status': paymentStatus,
      'action_at': actionAt.toIso8601String(),
      'trip': trip?.toJson(),
      'driver': driver?.toJson(),
      'passenger': passenger?.toJson(),
    };
  }
}

class Admin {
  final int id;
  final String authId; // UUID from auth.users
  final String email;
  final String firstName;
  final String lastName;
  final String role;
  final DateTime? lastSignIn;
  final DateTime updatedAt;
  final DateTime createdAt;

  Admin({
    required this.id,
    required this.authId,
    required this.email,
    required this.firstName,
    required this.lastName,
    required this.role,
    this.lastSignIn,
    required this.updatedAt,
    required this.createdAt,
  });

  String get fullName => "$firstName $lastName";

  factory Admin.fromJson(Map<String, dynamic> json) {
    final authUser = json['auth_user'] as Map<String, dynamic>?;

    return Admin(
      id: json['id'] as int,
      authId: json['auth_id'] as String,
      email: authUser?['email'] as String? ?? json['email'] as String,
      firstName: json['first_name'] as String,
      lastName: json['last_name'] as String,
      role: json['role'] as String,
      lastSignIn: json['last_sign_in'] != null
          ? DateTime.parse(json['last_sign_in'] as String)
          : null,
      updatedAt: DateTime.parse(json['updated_at'] as String),
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'auth_id': authId,
      'email': email,
      'first_name': firstName,
      'last_name': lastName,
      'role': role,
      'last_sign_in': lastSignIn?.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
      'created_at': createdAt.toIso8601String(),
    };
  }
}

// Payment Method Enum
enum PaymentMethod {
  cash,
  airtelMoney,
  mtnMomo,
  wallet;

  String get value {
    switch (this) {
      case PaymentMethod.cash:
        return 'cash';
      case PaymentMethod.airtelMoney:
        return 'airtel_money';
      case PaymentMethod.mtnMomo:
        return 'mtn_momo';
      case PaymentMethod.wallet:
        return 'wallet';
    }
  }

  static PaymentMethod fromString(String value) {
    switch (value) {
      case 'cash':
        return PaymentMethod.cash;
      case 'airtel_money':
        return PaymentMethod.airtelMoney;
      case 'mtn_momo':
        return PaymentMethod.mtnMomo;
      case 'wallet':
        return PaymentMethod.wallet;
      default:
        return PaymentMethod.cash;
    }
  }
}

// Wallet Model
class Wallet {
  final int id;
  final int? userId;
  final int? driverId;
  final int? passengerId;
  final double balance;
  final String? pinHash; // PIN hash is stored but not returned in queries
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;

  Wallet({
    required this.id,
    this.userId,
    this.driverId,
    this.passengerId,
    required this.balance,
    this.pinHash,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Wallet.fromJson(Map<String, dynamic> json) {
    return Wallet(
      id: (json['id'] as num).toInt(),
      userId: json['user_id'] != null ? (json['user_id'] as num).toInt() : null,
      driverId:
          json['driver_id'] != null ? (json['driver_id'] as num).toInt() : null,
      passengerId: json['passenger_id'] != null
          ? (json['passenger_id'] as num).toInt()
          : null,
      balance: (json['balance'] as num?)?.toDouble() ?? 0.0,
      pinHash: json['pin_hash'] as String?,
      isActive: json['is_active'] as bool? ?? true,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'driver_id': driverId,
      'passenger_id': passengerId,
      'balance': balance,
      'is_active': isActive,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  Map<String, dynamic> toJsonWithPin() {
    final json = toJson();
    if (pinHash != null) {
      json['pin_hash'] = pinHash;
    }
    return json;
  }
}

// Transaction Type Enum
enum TransactionType {
  deposit,
  withdrawal,
  transfer,
  payment,
  credit, // For when wallet receives money (e.g., driver receives trip payment)
  serviceFee,
  refund;

  String get value {
    switch (this) {
      case TransactionType.deposit:
        return 'deposit';
      case TransactionType.withdrawal:
        return 'withdrawal';
      case TransactionType.transfer:
        return 'transfer';
      case TransactionType.payment:
        return 'payment';
      case TransactionType.credit:
        return 'credit';
      case TransactionType.serviceFee:
        return 'service_fee';
      case TransactionType.refund:
        return 'refund';
    }
  }

  static TransactionType fromString(String value) {
    switch (value) {
      case 'deposit':
        return TransactionType.deposit;
      case 'withdrawal':
        return TransactionType.withdrawal;
      case 'transfer':
        return TransactionType.transfer;
      case 'payment':
        return TransactionType.payment;
      case 'credit':
        return TransactionType.credit;
      case 'service_fee':
        return TransactionType.serviceFee;
      case 'refund':
        return TransactionType.refund;
      default:
        return TransactionType.payment;
    }
  }
}

// Transaction Model
class Transaction {
  final int id;
  final int walletId;
  final double amount;
  final TransactionType type;
  final String description;
  final int? relatedWalletId; // For transfers
  final int? tripId; // For trip payments
  final String? reference;
  final double balanceBefore;
  final double balanceAfter;
  final DateTime createdAt;

  Transaction({
    required this.id,
    required this.walletId,
    required this.amount,
    required this.type,
    required this.description,
    this.relatedWalletId,
    this.tripId,
    this.reference,
    required this.balanceBefore,
    required this.balanceAfter,
    required this.createdAt,
  });

  factory Transaction.fromJson(Map<String, dynamic> json) {
    return Transaction(
      id: (json['id'] as num).toInt(),
      walletId: (json['wallet_id'] as num).toInt(),
      amount: (json['amount'] as num).toDouble(),
      type: TransactionType.fromString(json['type'] as String),
      description: json['description'] as String? ?? '',
      relatedWalletId: json['related_wallet_id'] != null
          ? (json['related_wallet_id'] as num).toInt()
          : null,
      tripId:
          json['trip_id'] != null ? (json['trip_id'] as num).toInt() : null,
      reference: json['reference'] as String?,
      balanceBefore: (json['balance_before'] as num).toDouble(),
      balanceAfter: (json['balance_after'] as num).toDouble(),
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'wallet_id': walletId,
      'amount': amount,
      'type': type.value,
      'description': description,
      'related_wallet_id': relatedWalletId,
      'trip_id': tripId,
      'reference': reference,
      'balance_before': balanceBefore,
      'balance_after': balanceAfter,
      'created_at': createdAt.toIso8601String(),
    };
  }
}

// Withdrawal Request Model
class WithdrawalRequest {
  final int id;
  final int walletId;
  final int userId;
  final double amount;
  final String status; // 'pending', 'approved', 'rejected', 'completed'
  final int? adminId; // Admin who approved/rejected
  final String? adminNotes;
  final DateTime requestedAt;
  final DateTime? processedAt;
  final DateTime createdAt;
  final DateTime updatedAt;
  final Wallet? wallet;
  final User? user;
  final User? admin;

  WithdrawalRequest({
    required this.id,
    required this.walletId,
    required this.userId,
    required this.amount,
    required this.status,
    this.adminId,
    this.adminNotes,
    required this.requestedAt,
    this.processedAt,
    required this.createdAt,
    required this.updatedAt,
    this.wallet,
    this.user,
    this.admin,
  });

  factory WithdrawalRequest.fromJson(Map<String, dynamic> json) {
    return WithdrawalRequest(
      id: (json['id'] as num).toInt(),
      walletId: (json['wallet_id'] as num).toInt(),
      userId: (json['user_id'] as num).toInt(),
      amount: (json['amount'] as num).toDouble(),
      status: json['status'] as String,
      adminId: json['admin_id'] != null ? (json['admin_id'] as num).toInt() : null,
      adminNotes: json['admin_notes'] as String?,
      requestedAt: DateTime.parse(json['requested_at'] as String),
      processedAt: json['processed_at'] != null
          ? DateTime.parse(json['processed_at'] as String)
          : null,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
      wallet: json['wallet'] != null
          ? Wallet.fromJson(json['wallet'] as Map<String, dynamic>)
          : null,
      user: json['user'] != null
          ? User.fromJson(json['user'] as Map<String, dynamic>)
          : null,
      admin: json['admin'] != null
          ? User.fromJson(json['admin'] as Map<String, dynamic>)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'wallet_id': walletId,
      'user_id': userId,
      'amount': amount,
      'status': status,
      'admin_id': adminId,
      'admin_notes': adminNotes,
      'requested_at': requestedAt.toIso8601String(),
      'processed_at': processedAt?.toIso8601String(),
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  bool get isPending => status == 'pending';
  bool get isApproved => status == 'approved';
  bool get isRejected => status == 'rejected';
  bool get isCompleted => status == 'completed';
}

// Service Fee Config Model
class ServiceFeeConfig {
  final int id;
  final double percentage;
  final int appWalletId;
  final bool isActive;
  final String? description;
  final DateTime createdAt;
  final DateTime updatedAt;

  ServiceFeeConfig({
    required this.id,
    required this.percentage,
    required this.appWalletId,
    required this.isActive,
    this.description,
    required this.createdAt,
    required this.updatedAt,
  });

  factory ServiceFeeConfig.fromJson(Map<String, dynamic> json) {
    return ServiceFeeConfig(
      id: (json['id'] as num).toInt(),
      percentage: (json['percentage'] as num).toDouble(),
      appWalletId: (json['app_wallet_id'] as num).toInt(),
      isActive: json['is_active'] as bool? ?? true,
      description: json['description'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'percentage': percentage,
      'app_wallet_id': appWalletId,
      'is_active': isActive,
      'description': description,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }
}