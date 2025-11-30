import "package:flutter/foundation.dart";
import "package:flutter/material.dart";
import "package:go_router/go_router.dart";
import "package:gomate/config/theme.dart";
import "package:gomate/utils/numbers.dart";
import "package:gomate/utils/session.dart";
import "package:gomate/utils/sms.dart";
import "package:gomate/widgets/custom_button.dart";
import "package:provider/provider.dart";
import "package:gomate/repositories/auth_repository.dart";

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _phoneController = TextEditingController();
  final _otpController = TextEditingController();
  bool _isLoading = false;
  bool _isValidPhone = false;

  @override
  void initState() {
    super.initState();
    _phoneController.addListener(_validatePhone);
  }

  @override
  void dispose() {
    _phoneController.removeListener(_validatePhone);
    _phoneController.dispose();
    _otpController.dispose();
    super.dispose();
  }

  void _validatePhone() {
    setState(() {
      // Improved validation for Uganda phone numbers
      final phone = _phoneController.text.trim();

      // Check if it's a valid Ugandan number in any format
      _isValidPhone = (phone.startsWith("+256") && phone.length == 13) ||
          (phone.startsWith("256") && phone.length == 12) ||
          (phone.startsWith("0") && phone.length == 10);
    });
  }

  void _showPhoneRequiredDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Phone Number Required"),
        content: const Text(
          "Please enter a valid phone number to create an account. "
          "We'll verify your number with an OTP before proceeding.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text("OK"),
          ),
        ],
      ),
    );
  }

  Future<void> _login() async {
    if (!_isValidPhone) return;

    setState(() => _isLoading = true);

    try {
      final authRepository = AuthRepository();
      final phoneFormats = normalizePhoneNumber(_phoneController.text);

      if (kDebugMode) {
        print("Attempting login with phone formats: $phoneFormats");
      }

      // Check if user exists in any of the possible phone formats
      bool userExists = false;
      String matchedPhoneFormat = "";

      for (final phoneFormat in phoneFormats) {
        userExists = await authRepository.verifyPhoneExists(phoneFormat);

        if (userExists) {
          matchedPhoneFormat = phoneFormat;
          break;
        }
      }

      if (!userExists) {
        if (!mounted) return;
        // Navigate to registration using GoRouter
        context.push('/register', extra: _phoneController.text);
        return;
      }

      // Generate OTP only for existing users
      final otp = generateOtp();

      // Format phone number for SMS
      final phoneNumber = matchedPhoneFormat.startsWith("0")
          ? "256${matchedPhoneFormat.substring(1)}"
          : matchedPhoneFormat.startsWith("+")
              ? matchedPhoneFormat.substring(1)
              : matchedPhoneFormat;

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
        await sessionProvider.set("phone", matchedPhoneFormat);
        if (kDebugMode) {
          print("OTP: $otp");
        }
        if (!mounted) return;
        context.push('/verify-otp', extra: matchedPhoneFormat);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Failed to send OTP")),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text(
                  "Error: An error occurred while sending OTP. Please try again.")),
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final content = Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Image.asset(
          "assets/images/gomate-logo-o.png",
          height: 120,
        ),
        const SizedBox(height: 48),
        TextFormField(
          controller: _phoneController,
          keyboardType: TextInputType.phone,
          decoration: const InputDecoration(
            labelText: "Phone Number",
            hintText: "e.g. 0771234567",
            prefixIcon: Icon(Icons.phone),
          ),
        ),
        const SizedBox(height: 24),
        CustomButton(
          onPressed: _isLoading ? null : _login,
          isLoading: _isLoading,
          text: "Continue",
        ),
        // Add divider and sign up section
        const SizedBox(height: 32),
        const Row(
          children: [
            Expanded(child: Divider()),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: Text("OR"),
            ),
            Expanded(child: Divider()),
          ],
        ),
        const SizedBox(height: 24),
        TextButton(
          onPressed: _isValidPhone && !_isLoading
              ? () => context.push('/register', extra: _phoneController.text)
              : _showPhoneRequiredDialog,
          style: TextButton.styleFrom(
            foregroundColor: _isValidPhone && !_isLoading
                ? AppTheme.primaryOrange
                : AppTheme.textLight,
          ),
          child: const Text("Create Account"),
        ),
      ],
    );

    if (kIsWeb) {
      return Scaffold(
        body: Center(
          child: SingleChildScrollView(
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
        ),
      );
    }

    return Scaffold(
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: MediaQuery.of(context).size.height -
                  MediaQuery.of(context).padding.top -
                  MediaQuery.of(context).padding.bottom,
            ),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Center(child: content),
            ),
          ),
        ),
      ),
    );
  }
}
