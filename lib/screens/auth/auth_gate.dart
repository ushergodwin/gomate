import "package:flutter/material.dart";
import "package:gomate/screens/auth/login_screen.dart";
import "package:gomate/screens/home/home_screen.dart";
import "package:gomate/utils/session.dart";
import "package:provider/provider.dart";

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<SessionProvider>(
      builder: (context, session, _) {
        if (session.isAuthenticated) {
          return const HomeScreen();
        }
        return const LoginScreen();
      },
    );
  }
}
