import 'package:flutter/foundation.dart';
import 'package:gomate/models/models.dart';
import 'package:gomate/repositories/wallet_repository.dart';
import 'package:gomate/repositories/auth_repository.dart';
import 'package:gomate/repositories/service_fee_repository.dart';
import 'package:gomate/utils/pin_validation.dart';

class WalletService {
  final WalletRepository _walletRepository = WalletRepository();
  final AuthRepository _authRepository = AuthRepository();
  final ServiceFeeRepository _serviceFeeRepository = ServiceFeeRepository();

  // Default service fee percentage (fallback if config not available)
  static const double defaultServiceFeePercentage = 10.0;

  /// Get effective service fee percentage from config or default
  double _getServiceFeePercentage(ServiceFeeConfig? config) {
    return config?.percentage ?? defaultServiceFeePercentage;
  }

  /// Get service fee config, fetching from repository if not provided
  Future<ServiceFeeConfig?> _getServiceFeeConfig(ServiceFeeConfig? config) async {
    if (config != null) return config;
    return await _serviceFeeRepository.fetchServiceFeeConfig();
  }

  /// Get wallet for current user
  Future<Wallet?> getWalletForUser(int userId) async {
    return await _walletRepository.getWalletByUserId(userId);
  }

  /// Get wallet for driver
  Future<Wallet?> getWalletForDriver(int driverId) async {
    return await _walletRepository.getWalletByDriverId(driverId);
  }

  /// Get wallet for passenger
  Future<Wallet?> getWalletForPassenger(int passengerId) async {
    return await _walletRepository.getWalletByPassengerId(passengerId);
  }

  /// Create wallet for user
  Future<Wallet> createWallet({
    required int userId,
    required String pin,
  }) async {
    try {
      // Validate PIN
      final pinValidationError = PinValidation.validatePin(pin);
      if (pinValidationError != null) {
        throw Exception(pinValidationError);
      }

      // Check if wallet already exists
      final existingWallet = await _walletRepository.getWalletByUserId(userId);
      if (existingWallet != null) {
        throw Exception('Wallet already exists for this user');
      }

      // Get driver/passenger info
      // Note: A user can only be EITHER a driver OR a passenger (not both)
      final driver = await _authRepository.getDriver(userId);
      final passenger = await _authRepository.getPassenger(userId);

      // Ensure user has a role (driver or passenger)
      if (driver == null && passenger == null) {
        throw Exception('User must be registered as either a driver or passenger before creating a wallet');
      }

      // Create wallet with the appropriate role ID
      final wallet = await _walletRepository.createWallet(
        userId: userId,
        pin: pin,
        driverId: driver?.id,      // Will be null if user is a passenger
        passengerId: passenger?.id, // Will be null if user is a driver
      );

      return wallet;
    } catch (e) {
      if (kDebugMode) {
        print('Error creating wallet: $e');
      }
      rethrow;
    }
  }

  /// Validate PIN
  Future<bool> validatePin(int walletId, String pin) async {
    return await _walletRepository.validatePin(walletId, pin);
  }

  /// Reset wallet PIN
  Future<bool> resetPin({
    required int walletId,
    required String newPin,
  }) async {
    try {
      // Validate PIN
      final pinValidationError = PinValidation.validatePin(newPin);
      if (pinValidationError != null) {
        throw Exception(pinValidationError);
      }

      return await _walletRepository.resetPin(
        walletId: walletId,
        newPin: newPin,
      );
    } catch (e) {
      if (kDebugMode) {
        print('Error resetting PIN: $e');
      }
      rethrow;
    }
  }

  /// Get wallet balance
  Future<double> getBalance(int walletId) async {
    final wallet = await _walletRepository.getWalletById(walletId);
    return wallet?.balance ?? 0.0;
  }

  /// Deposit amount to wallet
  Future<Transaction> deposit({
    required int walletId,
    required double amount,
    String? description,
    String? reference,
  }) async {
    try {
      if (amount <= 0) {
        throw Exception('Deposit amount must be greater than 0');
      }

      final wallet = await _walletRepository.getWalletById(walletId);
      if (wallet == null) {
        throw Exception('Wallet not found');
      }

      final balanceBefore = wallet.balance;
      final balanceAfter = balanceBefore + amount;

      // Update wallet balance
      await _walletRepository.updateBalance(
        walletId: walletId,
        newBalance: balanceAfter,
      );

      // Create transaction record
      final transaction = await _walletRepository.createTransaction(
        walletId: walletId,
        amount: amount,
        type: TransactionType.deposit,
        description: description ?? 'Deposit',
        reference: reference,
        balanceBefore: balanceBefore,
        balanceAfter: balanceAfter,
      );

      return transaction;
    } catch (e) {
      if (kDebugMode) {
        print('Error depositing to wallet: $e');
      }
      rethrow;
    }
  }

  /// Withdraw amount from wallet
  Future<Transaction> withdraw({
    required int walletId,
    required double amount,
    required String pin,
    String? description,
    String? reference,
  }) async {
    try {
      if (amount <= 0) {
        throw Exception('Withdrawal amount must be greater than 0');
      }

      // Validate PIN
      final isValidPin = await _walletRepository.validatePin(walletId, pin);
      if (!isValidPin) {
        throw Exception('Invalid PIN');
      }

      final wallet = await _walletRepository.getWalletById(walletId);
      if (wallet == null) {
        throw Exception('Wallet not found');
      }

      if (wallet.balance < amount) {
        throw Exception('Insufficient balance');
      }

      final balanceBefore = wallet.balance;
      final balanceAfter = balanceBefore - amount;

      // Update wallet balance
      await _walletRepository.updateBalance(
        walletId: walletId,
        newBalance: balanceAfter,
      );

      // Create transaction record
      final transaction = await _walletRepository.createTransaction(
        walletId: walletId,
        amount: amount,
        type: TransactionType.withdrawal,
        description: description ?? 'Withdrawal',
        reference: reference,
        balanceBefore: balanceBefore,
        balanceAfter: balanceAfter,
      );

      return transaction;
    } catch (e) {
      if (kDebugMode) {
        print('Error withdrawing from wallet: $e');
      }
      rethrow;
    }
  }

  /// Transfer amount between wallets
  Future<Map<String, Transaction>> transfer({
    required int fromWalletId,
    required int toWalletId,
    required double amount,
    required String pin,
    String? description,
    String? reference,
    int? tripId,
  }) async {
    try {
      if (amount <= 0) {
        throw Exception('Transfer amount must be greater than 0');
      }

      // Validate PIN
      final isValidPin = await _walletRepository.validatePin(fromWalletId, pin);
      if (!isValidPin) {
        throw Exception('Invalid PIN');
      }

      final fromWallet = await _walletRepository.getWalletById(fromWalletId);
      final toWallet = await _walletRepository.getWalletById(toWalletId);

      if (fromWallet == null) {
        throw Exception('Source wallet not found');
      }

      if (toWallet == null) {
        throw Exception('Destination wallet not found');
      }

      if (fromWallet.balance < amount) {
        throw Exception('Insufficient balance');
      }

      // Deduct from source wallet
      final fromBalanceBefore = fromWallet.balance;
      final fromBalanceAfter = fromBalanceBefore - amount;

      await _walletRepository.updateBalance(
        walletId: fromWalletId,
        newBalance: fromBalanceAfter,
      );

      // Create withdrawal transaction
      final withdrawalTransaction =
          await _walletRepository.createTransaction(
        walletId: fromWalletId,
        amount: amount,
        type: TransactionType.transfer,
        description: description ?? 'Transfer to wallet #$toWalletId',
        relatedWalletId: toWalletId,
        tripId: tripId,
        reference: reference,
        balanceBefore: fromBalanceBefore,
        balanceAfter: fromBalanceAfter,
      );

      // Add to destination wallet
      final toBalanceBefore = toWallet.balance;
      final toBalanceAfter = toBalanceBefore + amount;

      await _walletRepository.updateBalance(
        walletId: toWalletId,
        newBalance: toBalanceAfter,
      );

      // Create deposit transaction
      final depositTransaction = await _walletRepository.createTransaction(
        walletId: toWalletId,
        amount: amount,
        type: TransactionType.transfer,
        description: description ?? 'Transfer from wallet #$fromWalletId',
        relatedWalletId: fromWalletId,
        tripId: tripId,
        reference: reference,
        balanceBefore: toBalanceBefore,
        balanceAfter: toBalanceAfter,
      );

      return {
        'withdrawal': withdrawalTransaction,
        'deposit': depositTransaction,
      };
    } catch (e) {
      if (kDebugMode) {
        print('Error transferring between wallets: $e');
      }
      rethrow;
    }
  }

  /// Process trip payment - transfer from passenger wallet to driver wallet with service fee
  Future<Map<String, dynamic>> processTripPayment({
    required int passengerWalletId,
    required int driverWalletId,
    required double tripAmount,
    required String pin,
    required int tripId,
    ServiceFeeConfig? serviceFeeConfig,
  }) async {
    try {
      if (tripAmount <= 0) {
        throw Exception('Trip amount must be greater than 0');
      }

      // Get service fee config (fetch if not provided)
      final config = await _getServiceFeeConfig(serviceFeeConfig);
      if (config == null) {
        throw Exception('Service fee config not found. Please ensure service_fee_config is set up in the database.');
      }

      // Calculate service fee using config or default
      final serviceFeePercentage = _getServiceFeePercentage(config);
      final serviceFee = (tripAmount * serviceFeePercentage) / 100.0;
      final amountToDriver = tripAmount - serviceFee;

      // Get app wallet using configured ID from service fee config
      final appWallet = await _walletRepository.getAppWallet(config.appWalletId);
      if (appWallet == null) {
        throw Exception('App wallet not found (ID: ${config.appWalletId}). Please verify the app_wallet_id in service_fee_config.');
      }

      // Transfer full amount from passenger to driver (will be split)
      // Step 1: Withdraw from passenger wallet
      final passengerWallet =
          await _walletRepository.getWalletById(passengerWalletId);
      if (passengerWallet == null) {
        throw Exception('Passenger wallet not found');
      }

      if (passengerWallet.balance < tripAmount) {
        throw Exception('Insufficient balance in passenger wallet');
      }

      // Validate PIN
      final isValidPin =
          await _walletRepository.validatePin(passengerWalletId, pin);
      if (!isValidPin) {
        throw Exception('Invalid PIN');
      }

      final passengerBalanceBefore = passengerWallet.balance;
      final passengerBalanceAfter = passengerBalanceBefore - tripAmount;

      await _walletRepository.updateBalance(
        walletId: passengerWalletId,
        newBalance: passengerBalanceAfter,
      );

      // Create payment transaction for passenger
      final passengerTransaction =
          await _walletRepository.createTransaction(
        walletId: passengerWalletId,
        amount: tripAmount,
        type: TransactionType.payment,
        description: 'Trip payment',
        tripId: tripId,
        balanceBefore: passengerBalanceBefore,
        balanceAfter: passengerBalanceAfter,
      );

      // Step 2: Add service fee to app wallet
      final appBalanceBefore = appWallet.balance;
      final appBalanceAfter = appBalanceBefore + serviceFee;

      await _walletRepository.updateBalance(
        walletId: appWallet.id,
        newBalance: appBalanceAfter,
      );

      final serviceFeeTransaction =
          await _walletRepository.createTransaction(
        walletId: appWallet.id,
        amount: serviceFee,
        type: TransactionType.serviceFee,
        description: 'Service fee from trip #$tripId',
        tripId: tripId,
        balanceBefore: appBalanceBefore,
        balanceAfter: appBalanceAfter,
      );

      // Step 3: Add remaining amount to driver wallet
      final driverWallet =
          await _walletRepository.getWalletById(driverWalletId);
      if (driverWallet == null) {
        throw Exception('Driver wallet not found');
      }

      final driverBalanceBefore = driverWallet.balance;
      final driverBalanceAfter = driverBalanceBefore + amountToDriver;

      await _walletRepository.updateBalance(
        walletId: driverWalletId,
        newBalance: driverBalanceAfter,
      );

      final driverTransaction = await _walletRepository.createTransaction(
        walletId: driverWalletId,
        amount: amountToDriver,
        type: TransactionType.credit,
        description: 'Trip payment received',
        tripId: tripId,
        balanceBefore: driverBalanceBefore,
        balanceAfter: driverBalanceAfter,
      );

      return {
        'passengerTransaction': passengerTransaction,
        'driverTransaction': driverTransaction,
        'serviceFeeTransaction': serviceFeeTransaction,
        'serviceFee': serviceFee,
        'amountToDriver': amountToDriver,
      };
    } catch (e) {
      if (kDebugMode) {
        print('Error processing trip payment: $e');
      }
      rethrow;
    }
  }

  /// Process trip payment automatically (without PIN validation) - for completed trips
  /// This is used when processing payments automatically after trip completion
  Future<Map<String, dynamic>> processTripPaymentAutomatic({
    required int passengerWalletId,
    required int driverWalletId,
    required double tripAmount,
    required int tripId,
    ServiceFeeConfig? serviceFeeConfig,
  }) async {
    try {
      if (tripAmount <= 0) {
        throw Exception('Trip amount must be greater than 0');
      }

      // Calculate service fee using config or default
      final serviceFeePercentage = _getServiceFeePercentage(serviceFeeConfig);
      final serviceFee = (tripAmount * serviceFeePercentage) / 100.0;
      final amountToDriver = tripAmount - serviceFee;

      // Get app wallet ID from service fee config
      if (serviceFeeConfig == null) {
        throw Exception('Service fee config not found');
      }

      // Get app wallet using configured ID
      final appWallet = await _walletRepository.getAppWallet(serviceFeeConfig.appWalletId);
      if (appWallet == null) {
        throw Exception('App wallet not found (ID: ${serviceFeeConfig.appWalletId}). Please verify the app_wallet_id in service_fee_config.');
      }

      // Step 1: Withdraw from passenger wallet (no PIN validation for automatic processing)
      final passengerWallet =
          await _walletRepository.getWalletById(passengerWalletId);
      if (passengerWallet == null) {
        throw Exception('Passenger wallet not found');
      }

      if (passengerWallet.balance < tripAmount) {
        throw Exception('Insufficient balance in passenger wallet');
      }

      final passengerBalanceBefore = passengerWallet.balance;
      final passengerBalanceAfter = passengerBalanceBefore - tripAmount;

      await _walletRepository.updateBalance(
        walletId: passengerWalletId,
        newBalance: passengerBalanceAfter,
      );

      // Create payment transaction for passenger
      final passengerTransaction =
          await _walletRepository.createTransaction(
        walletId: passengerWalletId,
        amount: tripAmount,
        type: TransactionType.payment,
        description: 'Trip payment (automatic)',
        tripId: tripId,
        balanceBefore: passengerBalanceBefore,
        balanceAfter: passengerBalanceAfter,
      );

      // Step 2: Add service fee to app wallet
      final appBalanceBefore = appWallet.balance;
      final appBalanceAfter = appBalanceBefore + serviceFee;

      await _walletRepository.updateBalance(
        walletId: appWallet.id,
        newBalance: appBalanceAfter,
      );

      final serviceFeeTransaction =
          await _walletRepository.createTransaction(
        walletId: appWallet.id,
        amount: serviceFee,
        type: TransactionType.serviceFee,
        description: 'Service fee from trip #$tripId',
        tripId: tripId,
        balanceBefore: appBalanceBefore,
        balanceAfter: appBalanceAfter,
      );

      // Step 3: Add remaining amount to driver wallet
      final driverWallet =
          await _walletRepository.getWalletById(driverWalletId);
      if (driverWallet == null) {
        throw Exception('Driver wallet not found');
      }

      final driverBalanceBefore = driverWallet.balance;
      final driverBalanceAfter = driverBalanceBefore + amountToDriver;

      await _walletRepository.updateBalance(
        walletId: driverWalletId,
        newBalance: driverBalanceAfter,
      );

      final driverTransaction = await _walletRepository.createTransaction(
        walletId: driverWalletId,
        amount: amountToDriver,
        type: TransactionType.credit,
        description: 'Trip payment received',
        tripId: tripId,
        balanceBefore: driverBalanceBefore,
        balanceAfter: driverBalanceAfter,
      );

      return {
        'passengerTransaction': passengerTransaction,
        'driverTransaction': driverTransaction,
        'serviceFeeTransaction': serviceFeeTransaction,
        'serviceFee': serviceFee,
        'amountToDriver': amountToDriver,
      };
    } catch (e) {
      if (kDebugMode) {
        print('Error processing automatic trip payment: $e');
      }
      rethrow;
    }
  }

  /// Process trip payment for mobile money - add to driver wallet with service fee
  Future<Map<String, dynamic>> processMobileMoneyPayment({
    required int driverWalletId,
    required double tripAmount,
    required int tripId,
    ServiceFeeConfig? serviceFeeConfig,
  }) async {
    try {
      if (tripAmount <= 0) {
        throw Exception('Trip amount must be greater than 0');
      }

      // Calculate service fee using config or default
      final serviceFeePercentage = _getServiceFeePercentage(serviceFeeConfig);
      final serviceFee = (tripAmount * serviceFeePercentage) / 100.0;
      final amountToDriver = tripAmount - serviceFee;

      // Get app wallet ID from service fee config
      if (serviceFeeConfig == null) {
        throw Exception('Service fee config not found');
      }

      // Get app wallet using configured ID
      final appWallet = await _walletRepository.getAppWallet(serviceFeeConfig.appWalletId);
      if (appWallet == null) {
        throw Exception('App wallet not found (ID: ${serviceFeeConfig.appWalletId}). Please verify the app_wallet_id in service_fee_config.');
      }

      // Step 1: Add service fee to app wallet
      final appBalanceBefore = appWallet.balance;
      final appBalanceAfter = appBalanceBefore + serviceFee;

      await _walletRepository.updateBalance(
        walletId: appWallet.id,
        newBalance: appBalanceAfter,
      );

      final serviceFeeTransaction =
          await _walletRepository.createTransaction(
        walletId: appWallet.id,
        amount: serviceFee,
        type: TransactionType.serviceFee,
        description: 'Service fee from trip #$tripId (Mobile Money)',
        tripId: tripId,
        balanceBefore: appBalanceBefore,
        balanceAfter: appBalanceAfter,
      );

      // Step 2: Add remaining amount to driver wallet
      final driverWallet =
          await _walletRepository.getWalletById(driverWalletId);
      if (driverWallet == null) {
        throw Exception('Driver wallet not found');
      }

      final driverBalanceBefore = driverWallet.balance;
      final driverBalanceAfter = driverBalanceBefore + amountToDriver;

      await _walletRepository.updateBalance(
        walletId: driverWalletId,
        newBalance: driverBalanceAfter,
      );

      final driverTransaction = await _walletRepository.createTransaction(
        walletId: driverWalletId,
        amount: amountToDriver,
        type: TransactionType.credit,
        description: 'Trip payment received (Mobile Money)',
        tripId: tripId,
        balanceBefore: driverBalanceBefore,
        balanceAfter: driverBalanceAfter,
      );

      return {
        'driverTransaction': driverTransaction,
        'serviceFeeTransaction': serviceFeeTransaction,
        'serviceFee': serviceFee,
        'amountToDriver': amountToDriver,
      };
    } catch (e) {
      if (kDebugMode) {
        print('Error processing mobile money payment: $e');
      }
      rethrow;
    }
  }

  /// Get transactions for wallet
  Future<List<Transaction>> getTransactions(
    int walletId, {
    int? limit,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    return await _walletRepository.getWalletTransactions(
      walletId,
      limit: limit,
      startDate: startDate,
      endDate: endDate,
    );
  }

  /// Central method to process completed trip payment
  /// This handles both wallet and mobile money payments
  /// Prevents double crediting by checking if payment has already been processed
  Future<Map<String, dynamic>> processCompletedTripPayment({
    required Payment payment,
    required int tripId,
    required int driverId,
    int? passengerId,
    String? paymentMethod, // 'wallet', 'airtel_money', 'mtn_momo'
    ServiceFeeConfig? serviceFeeConfig,
  }) async {
    try {
      // Check if payment has already been processed by checking for existing transactions
      final driverWallet = await _walletRepository.getWalletByDriverId(driverId);
      if (driverWallet == null) {
        throw Exception('Driver wallet not found');
      }

      // Check if driver wallet already has a transaction for this trip and payment
      // Check for both credit transactions (driver receives) and payment transactions (passenger pays)
      final existingTransactions = await _walletRepository.getWalletTransactions(
        driverWallet.id,
        limit: 100,
      );
      
      final hasProcessedPayment = existingTransactions.any((tx) =>
        tx.tripId == tripId &&
        (tx.type == TransactionType.credit || tx.type == TransactionType.payment) &&
        (tx.description.contains('Trip payment') || tx.description.contains('Trip payment received')) &&
        tx.createdAt.isAfter(payment.createdAt.subtract(const Duration(minutes: 1)))
      );

      if (hasProcessedPayment) {
        debugPrint('Payment ${payment.id} has already been processed. Skipping wallet crediting.');
        return {'alreadyProcessed': true};
      }

      // Get service fee config
      final config = await _getServiceFeeConfig(serviceFeeConfig);
      if (config == null) {
        throw Exception('Service fee config not found');
      }

      final tripAmount = payment.amount;

      // Calculate service fee
      final serviceFeePercentage = _getServiceFeePercentage(config);
      final serviceFee = (tripAmount * serviceFeePercentage) / 100.0;
      final amountToDriver = tripAmount - serviceFee;

      // Get app wallet
      final appWallet = await _walletRepository.getAppWallet(config.appWalletId);
      if (appWallet == null) {
        throw Exception('App wallet not found (ID: ${config.appWalletId})');
      }

      // Process based on payment method
      if (paymentMethod?.toLowerCase() == 'wallet' && passengerId != null) {
        // Wallet payment: debit passenger, credit driver and app
        return await _processWalletPayment(
          passengerId: passengerId,
          driverWalletId: driverWallet.id,
          appWalletId: appWallet.id,
          tripAmount: tripAmount,
          serviceFee: serviceFee,
          amountToDriver: amountToDriver,
          tripId: tripId,
        );
      } else {
        // Mobile money payment: only credit driver and app (passenger already paid via mobile money)
        return await _processMobileMoneyPaymentInternal(
          driverWalletId: driverWallet.id,
          appWalletId: appWallet.id,
          tripAmount: tripAmount,
          serviceFee: serviceFee,
          amountToDriver: amountToDriver,
          tripId: tripId,
        );
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error processing completed trip payment: $e');
      }
      rethrow;
    }
  }

  /// Process wallet payment (debit passenger, credit driver and app)
  Future<Map<String, dynamic>> _processWalletPayment({
    required int passengerId,
    required int driverWalletId,
    required int appWalletId,
    required double tripAmount,
    required double serviceFee,
    required double amountToDriver,
    required int tripId,
  }) async {
    // Step 1: Debit passenger wallet
    final passengerWallet = await _walletRepository.getWalletByPassengerId(passengerId);
    if (passengerWallet == null) {
      throw Exception('Passenger wallet not found');
    }

    if (passengerWallet.balance < tripAmount) {
      throw Exception('Insufficient balance in passenger wallet');
    }

    final passengerBalanceBefore = passengerWallet.balance;
    final passengerBalanceAfter = passengerBalanceBefore - tripAmount;

    await _walletRepository.updateBalance(
      walletId: passengerWallet.id,
      newBalance: passengerBalanceAfter,
    );

    final passengerTransaction = await _walletRepository.createTransaction(
      walletId: passengerWallet.id,
      amount: tripAmount,
      type: TransactionType.payment,
      description: 'Trip payment (wallet)',
      tripId: tripId,
      balanceBefore: passengerBalanceBefore,
      balanceAfter: passengerBalanceAfter,
    );

    // Step 2 & 3: Credit app wallet (service fee) and driver wallet (remaining)
    return await _creditDriverAndAppWallets(
      driverWalletId: driverWalletId,
      appWalletId: appWalletId,
      serviceFee: serviceFee,
      amountToDriver: amountToDriver,
      tripId: tripId,
      paymentMethod: 'wallet',
      passengerTransaction: passengerTransaction,
    );
  }

  /// Process mobile money payment (credit driver and app only)
  Future<Map<String, dynamic>> _processMobileMoneyPaymentInternal({
    required int driverWalletId,
    required int appWalletId,
    required double tripAmount,
    required double serviceFee,
    required double amountToDriver,
    required int tripId,
  }) async {
    return await _creditDriverAndAppWallets(
      driverWalletId: driverWalletId,
      appWalletId: appWalletId,
      serviceFee: serviceFee,
      amountToDriver: amountToDriver,
      tripId: tripId,
      paymentMethod: 'mobile_money',
    );
  }

  /// Credit driver wallet and app wallet (service fee)
  Future<Map<String, dynamic>> _creditDriverAndAppWallets({
    required int driverWalletId,
    required int appWalletId,
    required double serviceFee,
    required double amountToDriver,
    required int tripId,
    required String paymentMethod,
    Transaction? passengerTransaction,
  }) async {
    // Step 1: Credit app wallet (service fee)
    final appWallet = await _walletRepository.getWalletById(appWalletId);
    if (appWallet == null) {
      throw Exception('App wallet not found');
    }

    final appBalanceBefore = appWallet.balance;
    final appBalanceAfter = appBalanceBefore + serviceFee;

    await _walletRepository.updateBalance(
      walletId: appWalletId,
      newBalance: appBalanceAfter,
    );

    final serviceFeeTransaction = await _walletRepository.createTransaction(
      walletId: appWalletId,
      amount: serviceFee,
      type: TransactionType.serviceFee,
      description: 'Service fee from trip #$tripId ($paymentMethod)',
      tripId: tripId,
      balanceBefore: appBalanceBefore,
      balanceAfter: appBalanceAfter,
    );

    // Step 2: Credit driver wallet (remaining amount)
    final driverWallet = await _walletRepository.getWalletById(driverWalletId);
    if (driverWallet == null) {
      throw Exception('Driver wallet not found');
    }

    final driverBalanceBefore = driverWallet.balance;
    final driverBalanceAfter = driverBalanceBefore + amountToDriver;

    await _walletRepository.updateBalance(
      walletId: driverWalletId,
      newBalance: driverBalanceAfter,
    );

    final driverTransaction = await _walletRepository.createTransaction(
      walletId: driverWalletId,
      amount: amountToDriver,
      type: TransactionType.credit,
      description: 'Trip payment received ($paymentMethod)',
      tripId: tripId,
      balanceBefore: driverBalanceBefore,
      balanceAfter: driverBalanceAfter,
    );

    final result = {
      'driverTransaction': driverTransaction,
      'serviceFeeTransaction': serviceFeeTransaction,
      'serviceFee': serviceFee,
      'amountToDriver': amountToDriver,
    };

    if (passengerTransaction != null) {
      result['passengerTransaction'] = passengerTransaction;
    }

    return result;
  }

  /// Top up wallet via mobile money payment
  /// This is called when a mobile money payment for wallet top-up is successful
  Future<Transaction> topUpWalletFromPayment({
    required int walletId,
    required double amount,
    required int paymentId,
  }) async {
    try {
      if (amount <= 0) {
        throw Exception('Top-up amount must be greater than 0');
      }

      final wallet = await _walletRepository.getWalletById(walletId);
      if (wallet == null) {
        throw Exception('Wallet not found');
      }

      final balanceBefore = wallet.balance;
      final balanceAfter = balanceBefore + amount;

      // Update wallet balance
      await _walletRepository.updateBalance(
        walletId: walletId,
        newBalance: balanceAfter,
      );

      // Create transaction record
      final transaction = await _walletRepository.createTransaction(
        walletId: walletId,
        amount: amount,
        type: TransactionType.deposit,
        description: 'Wallet top-up via Mobile Money',
        reference: 'payment_$paymentId',
        balanceBefore: balanceBefore,
        balanceAfter: balanceAfter,
      );

      return transaction;
    } catch (e) {
      if (kDebugMode) {
        print('Error topping up wallet from payment: $e');
      }
      rethrow;
    }
  }
}

