import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:gomate/config/theme.dart';
import 'package:gomate/utils/session.dart';
import 'package:gomate/utils/sms.dart';
import 'package:gomate/utils/numbers.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:sms_autofill/sms_autofill.dart';

class PinResetVerifyScreen extends StatefulWidget {
  const PinResetVerifyScreen({super.key});

  @override
  State<PinResetVerifyScreen> createState() => _PinResetVerifyScreenState();
}

class _PinResetVerifyScreenState extends State<PinResetVerifyScreen>
    with CodeAutoFill {
  final _tokenController = TextEditingController();
  bool _isLoading = false;
  bool _canResend = false;
  int _remainingTime = 60;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _startTimer();
    listenForCode(); // Start listening for SMS

    // Auto-submit when token is fully entered
    _tokenController.addListener(() {
      if (_tokenController.text.length == 6) {
        _verifyToken();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    cancel(); // Stop listening for SMS
    _tokenController.dispose();
    super.dispose();
  }

  void _startTimer() {
    setState(() {
      _canResend = false;
      _remainingTime = 60;
    });

    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() {
        if (_remainingTime > 0) {
          _remainingTime--;
        } else {
          _canResend = true;
          timer.cancel();
        }
      });
    });
  }

  @override
  void codeUpdated() {
    if (code != null) {
      _tokenController.text = code!;
      _verifyToken();
    }
  }

  Future<void> _verifyToken() async {
    if (_isLoading) return;

    final sessionProvider =
        Provider.of<SessionProvider>(context, listen: false);
    final storedToken = sessionProvider.get("pin_reset_token");
    final walletIdStr = sessionProvider.get("pin_reset_wallet_id");

    if (storedToken == null || walletIdStr == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Verification session expired. Please start again.'),
          backgroundColor: Colors.red,
        ),
      );
      context.pop();
      return;
    }

    if (_tokenController.text != storedToken) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Invalid verification code'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      // Token verified, navigate to set new PIN
      if (!mounted) return;
      context.push('/wallet/pin-reset/set-pin');
    } catch (e) {
      if (kDebugMode) {
        print('Error verifying token: $e');
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _resendToken() async {
    if (!_canResend) return;

    setState(() => _isLoading = true);

    try {
      final sessionProvider =
          Provider.of<SessionProvider>(context, listen: false);
      final user = sessionProvider.currentUser();

      if (user == null) {
        throw Exception('User not logged in');
      }

      // Generate new token
      final token = generateOtp();

      // Get user's phone number
      final phoneNumber = user.phoneNumber;
      if (phoneNumber == null || phoneNumber.isEmpty) {
        throw Exception('Phone number not found');
      }

      // Format phone number for SMS
      final formattedPhone = phoneNumber.startsWith("0")
          ? "256${phoneNumber.substring(1)}"
          : phoneNumber.startsWith("+")
              ? phoneNumber.substring(1)
              : phoneNumber;

      // Send SMS with verification token
      final sms = Sms(
        recipients: formattedPhone,
        message: "Your GoMate wallet PIN reset code is: $token\n",
      );

      final sent = await sms.send();
      if (!mounted) return;

      if (sent) {
        // Update stored token
        await sessionProvider.set("pin_reset_token", token);
        _startTimer(); // Restart the timer

        if (kDebugMode) {
          print("PIN reset token resent: $token");
        }

        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Verification code resent successfully'),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to resend verification code'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error resending token: $e');
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final sessionProvider = Provider.of<SessionProvider>(context, listen: false);
    final user = sessionProvider.currentUser();
    final phoneNumber = user?.phoneNumber ?? '';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Verify Code'),
        elevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 32),
                decoration: BoxDecoration(
                  color: AppTheme.primaryOrange.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryOrange,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.verified_user,
                        size: 48,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Enter Verification Code',
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: AppTheme.primaryOrange,
                          ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'We sent a code to $phoneNumber',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: Colors.grey[700],
                          ),
                      textAlign: TextAlign.center,
                      softWrap: true,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),

              // Token input
              TextFormField(
                controller: _tokenController,
                keyboardType: TextInputType.number,
                maxLength: 6,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 8,
                ),
                decoration: InputDecoration(
                  labelText: "Verification Code",
                  hintText: "000000",
                  prefixIcon: const Icon(Icons.lock),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(
                      color: AppTheme.primaryOrange,
                      width: 2,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Verify button
              SizedBox(
                height: 50,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _verifyToken,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryOrange,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        )
                      : const Text(
                          'Verify Code',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 16),

              // Resend button
              TextButton(
                onPressed: _canResend && !_isLoading ? _resendToken : null,
                child: Text(
                  _canResend
                      ? 'Resend Code'
                      : 'Resend Code in ${_remainingTime}s',
                  style: TextStyle(
                    color: _canResend
                        ? AppTheme.primaryOrange
                        : Colors.grey,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

