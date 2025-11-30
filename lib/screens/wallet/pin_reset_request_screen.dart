import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:gomate/config/theme.dart';
import 'package:gomate/utils/session.dart';
import 'package:gomate/utils/sms.dart';
import 'package:gomate/utils/numbers.dart';
import 'package:gomate/providers/wallet_provider.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';

class PinResetRequestScreen extends StatefulWidget {
  const PinResetRequestScreen({super.key});

  @override
  State<PinResetRequestScreen> createState() => _PinResetRequestScreenState();
}

class _PinResetRequestScreenState extends State<PinResetRequestScreen> {
  bool _isLoading = false;

  Future<void> _sendResetToken() async {
    setState(() => _isLoading = true);

    try {
      final sessionProvider =
          Provider.of<SessionProvider>(context, listen: false);
      final user = sessionProvider.currentUser();

      if (user == null) {
        throw Exception('User not logged in');
      }

      final walletProvider =
          Provider.of<WalletProvider>(context, listen: false);
      final wallet = walletProvider.wallet;

      if (wallet == null) {
        throw Exception('Wallet not found');
      }

      // Generate verification token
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
        // Store token and wallet ID in session for verification
        await sessionProvider.set("pin_reset_token", token);
        await sessionProvider.set("pin_reset_wallet_id", wallet.id.toString());

        if (kDebugMode) {
          print("PIN reset token sent: $token");
        }

        if (!mounted) return;
        // Navigate to verification screen
        context.push('/wallet/pin-reset/verify');
      } else {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to send verification code'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error sending PIN reset token: $e');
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
        title: const Text('Reset PIN'),
        elevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header section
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
                        Icons.lock_reset,
                        size: 48,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Reset Wallet PIN',
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: AppTheme.primaryOrange,
                          ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'We\'ll send a verification code to your phone number',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: Colors.grey[700],
                          ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),

              // Phone number display
              Card(
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Icon(
                        Icons.phone,
                        color: AppTheme.primaryOrange,
                        size: 24,
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Phone Number',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey[600],
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              phoneNumber,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Info text
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.blue.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: Colors.blue.withOpacity(0.3),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.info_outline,
                      color: Colors.blue[700],
                      size: 24,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'A verification code will be sent to this number. Make sure you have access to this phone.',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.blue[900],
                        ),
                        softWrap: true,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),

              // Send code button
              SizedBox(
                height: 50,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _sendResetToken,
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
                          'Send Verification Code',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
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

