import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:gomate/utils/numbers.dart';
import 'package:gomate/utils/sms.dart';
import 'package:provider/provider.dart';
import 'package:gomate/utils/session.dart';
import 'package:gomate/repositories/auth_repository.dart';
import 'package:sms_autofill/sms_autofill.dart';

class OtpVerificationScreen extends StatefulWidget {
  final String phoneNumber;

  const OtpVerificationScreen({
    super.key,
    required this.phoneNumber,
  });

  @override
  State<OtpVerificationScreen> createState() => _OtpVerificationScreenState();
}

class _OtpVerificationScreenState extends State<OtpVerificationScreen>
    with CodeAutoFill {
  final _otpController = TextEditingController();
  bool _isLoading = false;
  bool _canResend = false;
  int _remainingTime = 60;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _startOtpTimer();
    listenForCode(); // Start listening for SMS

    if (kDebugMode) {
      print("OTP Verification Screen initialized for ${widget.phoneNumber}");
    }

    // Auto-submit when OTP is fully entered
    _otpController.addListener(() {
      if (_otpController.text.length == 6) {
        _verifyOtp();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    cancel(); // Stop listening for SMS
    _otpController.dispose();
    super.dispose();
  }

  void _startOtpTimer() {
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
      _otpController.text = code!;
      _verifyOtp();
    }
  }

  Future<void> _verifyOtp() async {
    if (_isLoading) return;

    final sessionProvider =
        Provider.of<SessionProvider>(context, listen: false);
    final storedOtp = sessionProvider.get("otp");

    if (kDebugMode) {
      print("Verifying OTP: Entered=${_otpController.text}, Stored=$storedOtp");
    }

    if (_otpController.text != storedOtp) {
      if (kDebugMode) {
        print("Invalid OTP: ${_otpController.text} != $storedOtp");
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Invalid OTP")),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final authRepository = AuthRepository();
      final user = await authRepository.getUserByPhone(widget.phoneNumber);

      if (user != null) {
        // Store user data and mark as authenticated
        await sessionProvider.set("user", json.encode(user.toJson()));
        await sessionProvider.set("isAuthenticated", true);
        sessionProvider.remove("otp"); // Clean up OTP

        if (!mounted) return;

        // Forcefully clear navigation stack and go to home
        Future.microtask(() {
          if (!mounted) return;
          context.go('/');
        });
      }
    } catch (e) {
      if (kDebugMode) {
        print("Error during verification: $e");
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text(
                  "Error: An error occurred while verifying OTP. Please try again.")),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _resendOtp() async {
    if (!_canResend) return;

    setState(() => _isLoading = true);

    try {
      final otp = generateOtp();
      final phoneNumber = widget.phoneNumber.startsWith("0")
          ? "256${widget.phoneNumber.substring(1)}"
          : widget.phoneNumber;

      final sms = Sms(
        recipients: phoneNumber,
        message: "Your GoMate verification code is: $otp\n",
      );

      final sent = await sms.send();
      if (!mounted) return;

      if (sent) {
        final sessionProvider =
            Provider.of<SessionProvider>(context, listen: false);
        await sessionProvider.set("otp", otp);
        _startOtpTimer(); // Restart the timer
        if (kDebugMode) {
          print("OTP resent successfully: $otp");
        }
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("OTP resent successfully")),
        );
      } else {
        if (kDebugMode) {
          print("Failed to resend OTP");
        }
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Failed to resend OTP")),
        );
      }
    } catch (e) {
      if (kDebugMode) {
        print("Error resending OTP: $e");
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text(
                  "Error: An error occurred while resending OTP. Please try again.")),
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final content = Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          "Enter the OTP sent to ${widget.phoneNumber}",
          style: const TextStyle(fontSize: 16),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 24),
        TextFormField(
          controller: _otpController,
          keyboardType: TextInputType.number,
          maxLength: 6,
          decoration: const InputDecoration(
            labelText: "OTP",
            hintText: "Enter 6-digit code",
            prefixIcon: Icon(Icons.lock),
          ),
        ),
        const SizedBox(height: 24),
        ElevatedButton(
          onPressed: _isLoading ? null : _verifyOtp,
          child: _isLoading
              ? const CircularProgressIndicator()
              : const Text("Verify"),
        ),
        const SizedBox(height: 16),
        TextButton(
          onPressed: _canResend && !_isLoading ? _resendOtp : null,
          child: Text(
            _canResend ? "Resend OTP" : "Resend OTP in ${_remainingTime}s",
            style: TextStyle(
              color: _canResend ? Theme.of(context).primaryColor : Colors.grey,
            ),
          ),
        ),
      ],
    );

    if (kIsWeb) {
      return Scaffold(
        appBar: AppBar(
          title: const Text("Verify OTP"),
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Card(
              elevation: 4,
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: content,
              ),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text("Verify OTP"),
      ),
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: content,
        ),
      ),
    );
  }
}
