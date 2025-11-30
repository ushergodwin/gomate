import "package:flutter/material.dart";
import "package:go_router/go_router.dart";
import "package:gomate/config/theme.dart";
import "package:gomate/config/supabase_client.dart";
import "package:gomate/config/router.dart";
import "package:gomate/utils/session.dart";
import "package:gomate/providers/wallet_provider.dart";
import "package:provider/provider.dart";

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initSupabase();
  final sessionProvider = SessionProvider();
  await sessionProvider.ensureLoaded();
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => sessionProvider,
        ),
        ChangeNotifierProvider(
          create: (_) => WalletProvider(),
        ),
      ],
      child: GoMateApp(sessionProvider: sessionProvider),
    ),
  );
}

class GoMateApp extends StatelessWidget {
  final SessionProvider sessionProvider;

  const GoMateApp({
    super.key,
    required this.sessionProvider,
  });

  @override
  Widget build(BuildContext context) {
    final router = AppRouter(sessionProvider).router;

    return MaterialApp.router(
      title: "GoMate",
      theme: AppTheme.lightTheme,
      routerConfig: router,
      debugShowCheckedModeBanner: false,
    );
  }
}

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  bool _isLoading = true;
  bool _hasConnection = true;

  @override
  void initState() {
    super.initState();
    _checkConnectivityAndSession();
  }

  Future<void> _checkConnectivityAndSession() async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
      _hasConnection = true;
    });

    try {
      // Try to make a simple request to Supabase to verify actual connectivity
      await supabase.from('user').select('id').limit(1);

      if (!mounted) return;

      // Give some time to show splash screen
      await Future.delayed(const Duration(seconds: 2));

      if (!mounted) return;

      final sessionProvider =
          Provider.of<SessionProvider>(context, listen: false);

      if (sessionProvider.isAuthenticated) {
        if (!mounted) return;
        context.go('/home');
      } else {
        if (!mounted) return;
        context.go('/login');
      }
    } catch (e) {
      debugPrint('Error in splash screen: $e');
      if (!mounted) return;
      setState(() {
        _hasConnection = false;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset(
              'assets/images/gomate-logo.png',
              height: 100,
            ),
            const SizedBox(height: 24),
            if (!_hasConnection)
              Column(
                children: [
                  const Text(
                    "No Internet Connection",
                    style: TextStyle(fontSize: 18),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: _checkConnectivityAndSession,
                    child: const Text("Retry"),
                  ),
                ],
              )
            else if (_isLoading)
              const CircularProgressIndicator(),
          ],
        ),
      ),
    );
  }
}
