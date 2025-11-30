import "dart:convert";

import "package:flutter/material.dart";
import "package:gomate/config/supabase_client.dart";
import "package:go_router/go_router.dart";
import "package:supabase_flutter/supabase_flutter.dart" as supabase_auth;
import "package:provider/provider.dart";
import "package:gomate/utils/session.dart";
import "package:gomate/models/models.dart";

class AdminLoginScreen extends StatefulWidget {
  const AdminLoginScreen({super.key});

  @override
  State<AdminLoginScreen> createState() => _AdminLoginScreenState();
}

class _AdminLoginScreenState extends State<AdminLoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final response = await supabase.auth.signInWithPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );

      if (!mounted) return;

      if (response.user != null) {
        // Check if user is admin
        final adminData = await supabase
            .from("admins")
            .select()
            .eq("user_id", response.user!.id);

        if (adminData.isNotEmpty) {
          // Get user data using email
          final userData = await supabase
              .from("user")
              .select()
              .eq("email", _emailController.text.trim())
              .single();

          if (!mounted) return;

          // Update session with user data and admin status
          final sessionProvider =
              Provider.of<SessionProvider>(context, listen: false);
          final user = User.fromJson(userData);
          await sessionProvider.set('user', json.encode(user));
          await sessionProvider.set('isAuthenticated', true);
          await sessionProvider.set('isAdmin', true);

          if (!mounted) return;
          context.go('/admin/dashboard');
        } else {
          await supabase.auth.signOut();
          setState(() {
            _errorMessage = "You are not authorized to access admin panel";
          });
        }
      }
    } on supabase_auth.PostgrestException catch (error) {
      setState(() {
        _errorMessage = error.message;
      });
    } on supabase_auth.AuthException catch (error) {
      setState(() {
        _errorMessage = error.message;
      });
    } catch (error) {
      setState(() {
        _errorMessage = "An unexpected error occurred $error";
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: Card(
            elevation: 4,
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Image.asset(
                      "assets/images/gomate-logo-o.png",
                      height: 100,
                    ),
                    const SizedBox(height: 24),
                    const Text(
                      "Admin Login",
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 24),
                    TextFormField(
                      controller: _emailController,
                      decoration: const InputDecoration(
                        labelText: "Email",
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return "Please enter your email";
                        }
                        if (!value.contains("@")) {
                          return "Please enter a valid email";
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _passwordController,
                      decoration: const InputDecoration(
                        labelText: "Password",
                        border: OutlineInputBorder(),
                      ),
                      obscureText: true,
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return "Please enter your password";
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 24),
                    if (_errorMessage != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: Text(
                          _errorMessage!,
                          style: const TextStyle(
                            color: Colors.red,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _signIn,
                        child: _isLoading
                            ? const SizedBox(
                                width: 24,
                                height: 24,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Text("Sign In"),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
