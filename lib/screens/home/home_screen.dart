import "package:flutter/material.dart";
import "package:gomate/screens/home/tabs/activity_tab.dart";
import "package:gomate/screens/home/tabs/gomate_tab.dart";
import "package:gomate/screens/home/tabs/profile_tab.dart";
import "package:gomate/models/models.dart";
import "package:gomate/providers/wallet_provider.dart";
import "package:gomate/utils/session.dart";
import "package:gomate/screens/wallet/wallet_setup_screen.dart";
import "package:provider/provider.dart";
import "package:go_router/go_router.dart";

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 1; // Start with GoMate tab
  bool _isCheckingWallet = false;

  final List<Widget> _tabs = [
    const ActivityTab(),
    const GomateTab(),
    const ProfileTab(),
  ];

  @override
  void initState() {
    super.initState();
    _checkDriverWallet();
  }

  Future<void> _checkDriverWallet() async {
    final sessionProvider = Provider.of<SessionProvider>(context, listen: false);
    final user = sessionProvider.currentUser();
    
    if (user == null || user.role != UserRole.driver) {
      return;
    }

    if (user.driver == null) {
      return;
    }

    setState(() {
      _isCheckingWallet = true;
    });

    final walletProvider = Provider.of<WalletProvider>(context, listen: false);
    
    // Check wallet status (will use cached result if already checked)
    final hasWallet = await walletProvider.checkDriverWallet(user.driver!.id);
    
    if (mounted) {
      setState(() {
        _isCheckingWallet = false;
      });

      // If driver doesn't have wallet, navigate to setup
      if (!hasWallet) {
        // Use a post-frame callback to avoid navigation during build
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
    // Show loading while checking wallet
    if (_isCheckingWallet) {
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

    return Scaffold(
      body: _tabs[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.local_activity),
            label: "Activity",
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.home),
            label: "GoMate",
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person),
            label: "My Account",
          ),
        ],
      ),
    );
  }
}
