import 'package:flutter/material.dart';
import 'package:gomate/models/models.dart';
import 'package:gomate/providers/wallet_provider.dart';
import 'package:gomate/screens/wallet/wallet_setup_screen.dart';
import 'package:gomate/utils/session.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';

/// Widget that checks driver wallet status once and redirects if needed
/// This is a lightweight version that uses cached wallet status
class DriverWalletChecker extends StatefulWidget {
  final Widget child;

  const DriverWalletChecker({
    super.key,
    required this.child,
  });

  @override
  State<DriverWalletChecker> createState() => _DriverWalletCheckerState();
}

class _DriverWalletCheckerState extends State<DriverWalletChecker> {
  bool _hasChecked = false;

  @override
  void initState() {
    super.initState();
    _checkWallet();
  }

  Future<void> _checkWallet() async {
    if (_hasChecked) return;

    final sessionProvider = Provider.of<SessionProvider>(context, listen: false);
    final user = sessionProvider.currentUser();

    if (user == null || user.role != UserRole.driver || user.driver == null) {
      _hasChecked = true;
      return;
    }

    final walletProvider = Provider.of<WalletProvider>(context, listen: false);
    
    // Check wallet status (will use cached result if already checked)
    final hasWallet = await walletProvider.checkDriverWallet(user.driver!.id);
    
    if (mounted) {
      _hasChecked = true;
      
      // If driver doesn't have wallet, navigate to setup
      if (!hasWallet) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            context.go('/wallet/setup');
          }
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return widget.child;
  }
}

