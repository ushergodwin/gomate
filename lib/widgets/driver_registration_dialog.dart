import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gomate/models/models.dart';
import 'package:gomate/repositories/driver_repository.dart';
import 'package:gomate/config/theme.dart';

class DriverRegistrationDialog extends StatefulWidget {
  final int userId;
  final Function(Driver driver) onRegistered;

  const DriverRegistrationDialog({
    super.key,
    required this.userId,
    required this.onRegistered,
  });

  @override
  State<DriverRegistrationDialog> createState() =>
      _DriverRegistrationDialogState();
}

class _DriverRegistrationDialogState extends State<DriverRegistrationDialog> {
  final _formKey = GlobalKey<FormState>();
  final _licenseController = TextEditingController();
  bool _isLoading = false;

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final repository = DriverRepository();
      final driver = await repository.createDriver(
        userId: widget.userId,
        licenseNumber: _licenseController.text,
      );

      if (driver != null && mounted) {
        Navigator.of(context).pop();

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Successfully registered as a driver!"),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 2),
          ),
        );

        widget.onRegistered(driver);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Error: $e"),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text("Become a Driver"),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "To create trips, you need to register as a driver first.",
              style: TextStyle(color: AppTheme.textLight),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _licenseController,
              decoration: const InputDecoration(
                labelText: "Driver's License Number",
                prefixIcon: Icon(Icons.badge),
              ),
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(8),
              ],
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return "Please enter your license number";
                }
                if (value.length != 8) {
                  return "Please enter a valid License number";
                }
                return null;
              },
            ),
          ],
        ),
      ),
      actions: [
        Row(
          children: [
            Expanded(
              child: TextButton(
                onPressed:
                    _isLoading ? null : () => Navigator.of(context).pop(),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                child: const Text("Cancel"),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: ElevatedButton(
                onPressed: _isLoading ? null : _register,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                child: _isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor:
                              AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      )
                    : const Text("Register"),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
