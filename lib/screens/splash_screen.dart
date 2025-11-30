import "package:flutter/material.dart";
import "package:go_router/go_router.dart";
import "package:gomate/config/theme.dart";
import "package:gomate/utils/session.dart";
import "package:provider/provider.dart";
import "package:connectivity_plus/connectivity_plus.dart";

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _checkConnectivityAndSession();
  }

  Future<void> _checkConnectivityAndSession() async {
    try {
      // Check connectivity
      final connectivityResult = await Connectivity().checkConnectivity();
      final hasConnection = connectivityResult != ConnectivityResult.none;

      if (!mounted) return;
      if (!hasConnection) return;

      final sessionProvider =
          Provider.of<SessionProvider>(context, listen: false);

      // Wait for session to be loaded
      await sessionProvider.ensureLoaded();

      // Give some time to show splash screen
      await Future.delayed(const Duration(seconds: 2));

      if (!mounted) return;

      if (sessionProvider.isAuthenticated) {
        context.go('/');
      } else {
        context.go('/login');
      }
    } catch (e) {
      if (mounted) {}
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.primaryOrange,
      body: Center(
        child: Image.asset(
          "assets/images/gomate-logo-w.png",
          height: 120,
        ),
      ),
    );
  }
}
