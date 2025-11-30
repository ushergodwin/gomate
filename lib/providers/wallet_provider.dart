import 'package:flutter/foundation.dart';
import 'package:gomate/models/models.dart';
import 'package:gomate/services/wallet_service.dart';
import 'package:gomate/repositories/service_fee_repository.dart';

class WalletProvider extends ChangeNotifier {
  final WalletService _walletService = WalletService();
  final ServiceFeeRepository _serviceFeeRepository = ServiceFeeRepository();

  Wallet? _wallet;
  bool _isLoading = false;
  String? _errorMessage;
  List<Transaction> _transactions = [];
  ServiceFeeConfig? _serviceFeeConfig;
  bool _driverWalletChecked = false;
  bool _driverHasWallet = false;

  Wallet? get wallet => _wallet;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  List<Transaction> get transactions => _transactions;
  double get balance => _wallet?.balance ?? 0.0;
  bool get hasWallet => _wallet != null;
  ServiceFeeConfig? get serviceFeeConfig => _serviceFeeConfig;
  bool get driverWalletChecked => _driverWalletChecked;
  bool get driverHasWallet => _driverHasWallet;

  WalletProvider() {
    // Load service fee config on initialization
    loadServiceFeeConfig();
  }

  /// Load service fee configuration from Supabase
  Future<void> loadServiceFeeConfig() async {
    try {
      _serviceFeeConfig = await _serviceFeeRepository.fetchServiceFeeConfig();
      notifyListeners();
    } catch (e) {
      if (kDebugMode) {
        print('Error loading service fee config: $e');
      }
      // Don't set error message for service fee config failures
      // It's not critical and should fallback to default
    }
  }

  /// Load wallet for user
  Future<void> loadWallet(int userId) async {
    _setLoading(true);
    _errorMessage = null;

    try {
      _wallet = await _walletService.getWalletForUser(userId);
      // Reload service fee config when wallet data refreshes
      await loadServiceFeeConfig();
      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
    } finally {
      _setLoading(false);
    }
  }

  /// Load wallet for driver
  Future<void> loadDriverWallet(int driverId) async {
    _setLoading(true);
    _errorMessage = null;

    try {
      _wallet = await _walletService.getWalletForDriver(driverId);
      // Update driver wallet status
      _driverWalletChecked = true;
      _driverHasWallet = _wallet != null;
      // Reload service fee config when wallet data refreshes
      await loadServiceFeeConfig();
      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
    } finally {
      _setLoading(false);
    }
  }

  /// Check if driver has wallet (one-time check, cached result)
  Future<bool> checkDriverWallet(int driverId) async {
    // If already checked, return cached result
    if (_driverWalletChecked) {
      return _driverHasWallet;
    }

    try {
      _wallet = await _walletService.getWalletForDriver(driverId);
      _driverWalletChecked = true;
      _driverHasWallet = _wallet != null;
      notifyListeners();
      return _driverHasWallet;
    } catch (e) {
      if (kDebugMode) {
        print('Error checking driver wallet: $e');
      }
      _driverWalletChecked = true;
      _driverHasWallet = false;
      notifyListeners();
      return false;
    }
  }

  /// Reset driver wallet check (call when wallet is created)
  void resetDriverWalletCheck() {
    _driverWalletChecked = false;
    _driverHasWallet = false;
    notifyListeners();
  }

  /// Load wallet for passenger
  Future<void> loadPassengerWallet(int passengerId) async {
    _setLoading(true);
    _errorMessage = null;

    try {
      _wallet = await _walletService.getWalletForPassenger(passengerId);
      // Reload service fee config when wallet data refreshes
      await loadServiceFeeConfig();
      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
    } finally {
      _setLoading(false);
    }
  }

  /// Create wallet
  Future<bool> createWallet({
    required int userId,
    required String pin,
  }) async {
    _setLoading(true);
    _errorMessage = null;

    try {
      _wallet = await _walletService.createWallet(
        userId: userId,
        pin: pin,
      );
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    } finally {
      _setLoading(false);
    }
  }

  /// Validate PIN
  Future<bool> validatePin(String pin) async {
    if (_wallet == null) return false;

    _setLoading(true);
    try {
      final isValid =
          await _walletService.validatePin(_wallet!.id, pin);
      return isValid;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    } finally {
      _setLoading(false);
    }
  }

  /// Refresh wallet balance
  Future<void> refreshWallet() async {
    if (_wallet == null) return;

    _setLoading(true);
    try {
      final updatedWallet = await _walletService.getWalletForUser(
        _wallet!.userId ?? 0,
      );
      if (updatedWallet != null) {
        _wallet = updatedWallet;
        notifyListeners();
      }
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
    } finally {
      _setLoading(false);
    }
  }

  /// Deposit to wallet
  Future<bool> deposit({
    required double amount,
    String? description,
    String? reference,
  }) async {
    if (_wallet == null) {
      _errorMessage = 'Wallet not loaded';
      notifyListeners();
      return false;
    }

    _setLoading(true);
    _errorMessage = null;

    try {
      await _walletService.deposit(
        walletId: _wallet!.id,
        amount: amount,
        description: description,
        reference: reference,
      );

      // Refresh wallet balance
      await refreshWallet();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    } finally {
      _setLoading(false);
    }
  }

  /// Withdraw from wallet
  Future<bool> withdraw({
    required double amount,
    required String pin,
    String? description,
    String? reference,
  }) async {
    if (_wallet == null) {
      _errorMessage = 'Wallet not loaded';
      notifyListeners();
      return false;
    }

    _setLoading(true);
    _errorMessage = null;

    try {
      await _walletService.withdraw(
        walletId: _wallet!.id,
        amount: amount,
        pin: pin,
        description: description,
        reference: reference,
      );

      // Refresh wallet balance
      await refreshWallet();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    } finally {
      _setLoading(false);
    }
  }

  /// Load transactions
  Future<void> loadTransactions({
    int? limit,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    if (_wallet == null) return;

    _setLoading(true);
    _errorMessage = null;

    try {
      _transactions = await _walletService.getTransactions(
        _wallet!.id,
        limit: limit,
        startDate: startDate,
        endDate: endDate,
      );
      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
    } finally {
      _setLoading(false);
    }
  }

  /// Clear wallet data (but keep service fee config)
  void clear() {
    _wallet = null;
    _transactions = [];
    _errorMessage = null;
    notifyListeners();
  }

  /// Clear all data including service fee config
  void clearAll() {
    _wallet = null;
    _transactions = [];
    _errorMessage = null;
    _serviceFeeConfig = null;
    _driverWalletChecked = false;
    _driverHasWallet = false;
    notifyListeners();
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }
}

