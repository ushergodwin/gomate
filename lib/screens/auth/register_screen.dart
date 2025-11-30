import "package:flutter/foundation.dart";
import "package:flutter/material.dart";
import "package:flutter/services.dart";
import "package:go_router/go_router.dart";
import "package:gomate/models/models.dart";
import "package:gomate/repositories/auth_repository.dart";
import "package:gomate/utils/numbers.dart";
import "package:gomate/utils/session.dart";
import "package:gomate/utils/sms.dart";
import "package:gomate/widgets/custom_button.dart";
import "package:provider/provider.dart";
import "package:gomate/config/theme.dart";

class RegisterScreen extends StatefulWidget {
  final String phoneNumber;

  const RegisterScreen({
    super.key,
    required this.phoneNumber,
  });

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;
  UserRole? _selectedRole; // User must select driver or passenger

  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _dobController = TextEditingController();
  DateTime? _selectedDate;
  final _ninController = TextEditingController();
  final _licenseController = TextEditingController(); // For driver registration

  Future<void> _selectDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now().subtract(const Duration(days: 365 * 18)),
      firstDate: DateTime(1940),
      lastDate: DateTime.now().subtract(const Duration(days: 365 * 16)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppTheme.primaryOrange,
              onPrimary: Colors.white,
              onSurface: Colors.black,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null && mounted) {
      final now = DateTime.now();
      final age = now.year -
          picked.year -
          ((now.month < picked.month ||
                  (now.month == picked.month && now.day < picked.day))
              ? 1
              : 0);
      if (age < 16) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text("You must be at least 16 years old to register.")),
        );
        return;
      }
      setState(() {
        _selectedDate = picked;
        _dobController.text =
            "${_selectedDate!.day}/${_selectedDate!.month}/${_selectedDate!.year}";
      });
    }
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;
    
    if (_selectedDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please select your date of birth")),
      );
      return;
    }

    if (_selectedRole == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Please select whether you're a driver or passenger"),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final authRepository = AuthRepository();

      // Check if phone number exists
      final phoneExists =
          await authRepository.verifyPhoneExists(widget.phoneNumber);
      if (phoneExists) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
                "This phone number is already registered. Please login instead."),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      // Proceed with registration
      final success = await authRepository.createUser(
        firstName: _firstNameController.text,
        lastName: _lastNameController.text,
        email: _emailController.text,
        phoneNumber: widget.phoneNumber,
        dob: _selectedDate!,
        nin: _ninController.text,
        role: _selectedRole!,
        licenseNumber: _selectedRole == UserRole.driver
            ? _licenseController.text.trim()
            : null,
      );

      if (success && mounted) {
        // Generate OTP for verification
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
        if (kDebugMode) {
          print("OTP: $otp");
        }
        if (sent) {
          final sessionProvider =
              Provider.of<SessionProvider>(context, listen: false);
          await sessionProvider.set("otp", otp);
          await sessionProvider.set("phone", widget.phoneNumber);
          if (!mounted) return;
          context.push('/verify-otp', extra: widget.phoneNumber);
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Failed to send verification code")),
          );
        }
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Registration failed")),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error: $e")),
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Sign Up"),
        elevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header section
              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
                decoration: BoxDecoration(
                  color: AppTheme.primaryOrange.withOpacity(0.1),
                ),
                child: Column(
                  children: [
                    const Icon(
                      Icons.person_add_alt_1,
                      size: 48,
                      color: AppTheme.primaryOrange,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      "Create Account",
                      style:
                          Theme.of(context).textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      "Enter your details to sign up for GoMate",
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: Colors.grey[600],
                          ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Phone Number (read-only)
                      Card(
                        elevation: 2,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: TextFormField(
                            initialValue: widget.phoneNumber,
                            readOnly: true,
                            decoration: const InputDecoration(
                              labelText: "Phone Number",
                              prefixIcon: Icon(Icons.phone),
                              border: OutlineInputBorder(),
                              filled: true,
                              fillColor: Colors.white,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      // Role Selection (Driver or Passenger)
                      Card(
                        elevation: 2,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "I want to register as:",
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(
                                      fontWeight: FontWeight.bold,
                                    ),
                              ),
                              const SizedBox(height: 12),
                              RadioListTile<UserRole>(
                                title: const Text("Driver"),
                                subtitle: const Text(
                                  "I want to offer rides and create trips",
                                  style: TextStyle(fontSize: 12),
                                ),
                                value: UserRole.driver,
                                groupValue: _selectedRole,
                                onChanged: (UserRole? value) {
                                  setState(() {
                                    _selectedRole = value;
                                  });
                                },
                                contentPadding: EdgeInsets.zero,
                                activeColor: AppTheme.primaryOrange,
                              ),
                              RadioListTile<UserRole>(
                                title: const Text("Passenger"),
                                subtitle: const Text(
                                  "I want to book rides and join trips",
                                  style: TextStyle(fontSize: 12),
                                ),
                                value: UserRole.passenger,
                                groupValue: _selectedRole,
                                onChanged: (UserRole? value) {
                                  setState(() {
                                    _selectedRole = value;
                                  });
                                },
                                contentPadding: EdgeInsets.zero,
                                activeColor: AppTheme.primaryOrange,
                              ),
                            ],
                          ),
                        ),
                      ),
                      // License Number (only for drivers)
                      if (_selectedRole == UserRole.driver) ...[
                        const SizedBox(height: 16),
                        Card(
                          elevation: 2,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: TextFormField(
                              controller: _licenseController,
                              decoration: const InputDecoration(
                                labelText: "Driver's License Number",
                                prefixIcon: Icon(Icons.badge),
                                border: OutlineInputBorder(),
                                filled: true,
                                fillColor: Colors.white,
                                helperText: "Enter your 8-digit license number",
                              ),
                              keyboardType: TextInputType.number,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                                LengthLimitingTextInputFormatter(8),
                              ],
                              validator: (value) {
                                if (_selectedRole == UserRole.driver) {
                                  if (value == null || value.isEmpty) {
                                    return "License number is required for drivers";
                                  }
                                  if (value.length != 8) {
                                    return "License number must be 8 digits";
                                  }
                                }
                                return null;
                              },
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      // Name fields
                      Card(
                        elevation: 2,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            children: [
                              TextFormField(
                                controller: _firstNameController,
                                textCapitalization: TextCapitalization.words,
                                decoration: const InputDecoration(
                                  labelText: "First Name",
                                  prefixIcon: Icon(Icons.person_outline),
                                  border: OutlineInputBorder(),
                                  filled: true,
                                  fillColor: Colors.white,
                                ),
                                validator: (value) {
                                  if (value == null || value.isEmpty) {
                                    return "Please enter your first name";
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 16),
                              TextFormField(
                                controller: _lastNameController,
                                textCapitalization: TextCapitalization.words,
                                decoration: const InputDecoration(
                                  labelText: "Last Name",
                                  prefixIcon: Icon(Icons.person_outline),
                                  border: OutlineInputBorder(),
                                  filled: true,
                                  fillColor: Colors.white,
                                ),
                                validator: (value) {
                                  if (value == null || value.isEmpty) {
                                    return "Please enter your last name";
                                  }
                                  return null;
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      // Email
                      Card(
                        elevation: 2,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: TextFormField(
                            controller: _emailController,
                            keyboardType: TextInputType.emailAddress,
                            decoration: const InputDecoration(
                              labelText: "Email",
                              prefixIcon: Icon(Icons.email_outlined),
                              border: OutlineInputBorder(),
                              filled: true,
                              fillColor: Colors.white,
                            ),
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return "Please enter your email";
                              }
                              if (!RegExp(
                                      r"^[a-zA-Z0-9.]+@[a-zA-Z0-9]+\.[a-zA-Z]+")
                                  .hasMatch(value)) {
                                return "Please enter a valid email";
                              }
                              return null;
                            },
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      // Date of Birth
                      Card(
                        elevation: 2,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: GestureDetector(
                            onTap: _selectDate,
                            child: AbsorbPointer(
                              child: TextFormField(
                                controller: _dobController,
                                decoration: const InputDecoration(
                                  labelText: "Date of Birth",
                                  prefixIcon: Icon(Icons.calendar_today),
                                  hintText: "Select your date of birth",
                                  border: OutlineInputBorder(),
                                  filled: true,
                                  fillColor: Colors.white,
                                ),
                                validator: (value) {
                                  if (_selectedDate == null) {
                                    return "Please select your date of birth";
                                  }
                                  return null;
                                },
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      // NIN
                      Card(
                        elevation: 2,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: TextFormField(
                            controller: _ninController,
                            decoration: const InputDecoration(
                              labelText: "NIN (National ID Number)",
                              prefixIcon: Icon(Icons.badge_outlined),
                              border: OutlineInputBorder(),
                              filled: true,
                              fillColor: Colors.white,
                            ),
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return "Please enter your NIN";
                              }
                              return null;
                            },
                          ),
                        ),
                      ),
                      const SizedBox(height: 32),
                      CustomButton(
                        onPressed: _isLoading ? null : _register,
                        isLoading: _isLoading,
                        text: "Proceed",
                      ),
                    ],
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
