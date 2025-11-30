import 'package:flutter/material.dart';
import 'package:gomate/models/models.dart';
import 'package:gomate/providers/wallet_provider.dart';
import 'package:gomate/screens/wallet/wallet_setup_screen.dart';
import 'package:gomate/utils/session.dart';
import 'package:provider/provider.dart';

/// Widget that ensures drivers have a wallet before accessing driver features
class DriverWalletGate extends StatefulWidget {
  final Widget child;

  const DriverWalletGate({
    super.key,
    required this.child,
  });

  @override
  State<DriverWalletGate> createState() => _DriverWalletGateState();
}

class _DriverWalletGateState extends State<DriverWalletGate> {
  bool _isChecking = true;
  bool _hasWallet = false;

  @override
  void initState() {
    super.initState();
    _checkWallet();
  }

  Future<void> _checkWallet() async {
    final sessionProvider = Provider.of<SessionProvider>(context, listen: false);
    final user = sessionProvider.currentUser();

    if (user == null || user.driver == null) {
      setState(() {
        _isChecking = false;
        _hasWallet = true; // Allow non-drivers through
      });
      return;
    }

    final walletProvider = Provider.of<WalletProvider>(context, listen: false);
    await walletProvider.loadDriverWallet(user.driver!.id);

    if (mounted) {
      setState(() {
        _hasWallet = walletProvider.hasWallet;
        _isChecking = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isChecking) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const CircularProgressIndicator(),
              const SizedBox(height: 16),
              Text(
                'Checking wallet...',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
          ),
        ),
      );
    }

    if (!_hasWallet) {
      return WalletSetupScreen(
        onWalletCreated: () {
          // Refresh wallet check when wallet is created
          setState(() {
            _isChecking = true;
          });
          _checkWallet();
        },
      );
    }

    return widget.child;
  }
}

