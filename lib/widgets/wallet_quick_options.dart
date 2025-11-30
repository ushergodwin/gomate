import 'package:flutter/material.dart';
import 'package:gomate/config/theme.dart';
import 'package:gomate/providers/wallet_provider.dart';
import 'package:gomate/services/wallet_service.dart';
import 'package:gomate/utils/session.dart';
import 'package:gomate/widgets/pin_entry_bottom_sheet.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

class WalletQuickOptions extends StatefulWidget {
  const WalletQuickOptions({super.key});

  @override
  State<WalletQuickOptions> createState() => _WalletQuickOptionsState();
}

class _WalletQuickOptionsState extends State<WalletQuickOptions> {
  bool _isBalanceVisible = false;
  bool _isLoadingWallet = false;

  @override
  void initState() {
    super.initState();
    _loadWallet();
  }

  Future<void> _loadWallet() async {
    final sessionProvider =
        Provider.of<SessionProvider>(context, listen: false);
    final user = sessionProvider.currentUser();

    if (user == null) return;

    setState(() => _isLoadingWallet = true);

    final walletProvider =
        Provider.of<WalletProvider>(context, listen: false);
    await walletProvider.loadWallet(user.id);

    if (mounted) {
      setState(() => _isLoadingWallet = false);
    }
  }

  Future<void> _showPinEntrySheet() async {
    final walletProvider =
        Provider.of<WalletProvider>(context, listen: false);
    final wallet = walletProvider.wallet;

    if (wallet == null) return;

    String? errorMessage;

    await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) {
          return PinEntryBottomSheet(
            title: 'View Wallet Balance',
            errorMessage: errorMessage,
            onPinEntered: (pin) async {
              final walletService = WalletService();
              final isValid = await walletService.validatePin(wallet.id, pin);

              if (!mounted) return;

              if (isValid) {
                setState(() {
                  _isBalanceVisible = true;
                });
                Navigator.of(context).pop();
              } else {
                setModalState(() {
                  errorMessage = 'Invalid PIN. Please try again.';
                });
              }
            },
          );
        },
      ),
    );
  }

  void _toggleBalanceVisibility() {
    if (_isBalanceVisible) {
      setState(() {
        _isBalanceVisible = false;
      });
    } else {
      _showPinEntrySheet();
    }
  }

  void _navigateToWalletSetup() {
    context.push('/wallet/setup').then((_) {
      // Reload wallet after setup
      _loadWallet();
    });
  }

  Future<void> _navigateToWalletDashboard() async {
    final walletProvider = Provider.of<WalletProvider>(context, listen: false);
    final wallet = walletProvider.wallet;

    if (wallet == null) {
      // If no wallet, navigate to setup
      _navigateToWalletSetup();
      return;
    }

    // Show PIN entry before navigating to wallet dashboard
    String? errorMessage;

    final shouldNavigate = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) {
          return PinEntryBottomSheet(
            title: 'Access Wallet Dashboard',
            errorMessage: errorMessage,
            onPinEntered: (pin) async {
              final walletService = WalletService();
              final isValid = await walletService.validatePin(wallet.id, pin);

              if (!mounted) return;

              if (isValid) {
                Navigator.of(context).pop(true); // Return true to indicate success
              } else {
                setModalState(() {
                  errorMessage = 'Invalid PIN. Please try again.';
                });
              }
            },
          );
        },
      ),
    );

    // Navigate to wallet dashboard if PIN was validated
    if (shouldNavigate == true && mounted) {
      context.push('/wallet');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<WalletProvider>(
      builder: (context, walletProvider, _) {
        final hasWallet = walletProvider.hasWallet;
        final balance = walletProvider.balance;

        if (_isLoadingWallet) {
          return Card(
            elevation: 4,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            child: Container(
              padding: const EdgeInsets.all(24),
              child: const Center(
                child: CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(
                    AppTheme.primaryOrange,
                  ),
                ),
              ),
            ),
          );
        }

        if (!hasWallet) {
          // Show setup PIN option
          return Card(
            elevation: 4,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    AppTheme.primaryOrange.withOpacity(0.1),
                    AppTheme.primaryOrange.withOpacity(0.05),
                  ],
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryOrange.withOpacity(0.2),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.account_balance_wallet,
                      color: AppTheme.primaryOrange,
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'Set Up Wallet',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Create a PIN to secure your wallet',
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: _navigateToWalletSetup,
                    icon: const Icon(Icons.arrow_forward_ios),
                    color: AppTheme.primaryOrange,
                  ),
                ],
              ),
            ),
          );
        }

        // Show wallet balance with eye icon
        return Card(
          elevation: 4,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          child: InkWell(
            onTap: _navigateToWalletDashboard,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    AppTheme.primaryOrange.withOpacity(0.1),
                    AppTheme.primaryOrange.withOpacity(0.05),
                  ],
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryOrange.withOpacity(0.2),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.account_balance_wallet,
                      color: AppTheme.primaryOrange,
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'Wallet Balance',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _isBalanceVisible
                              ? NumberFormat.currency(
                                  symbol: 'UGX ',
                                  decimalDigits: 0,
                                ).format(balance)
                              : '••••••',
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textDark,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: _toggleBalanceVisibility,
                    icon: Icon(
                      _isBalanceVisible
                          ? Icons.visibility
                          : Icons.visibility_off,
                      color: AppTheme.primaryOrange,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

