import "package:flutter/material.dart";
import "package:gomate/config/supabase_client.dart";
import "package:gomate/models/models.dart";
import "package:gomate/utils/pdf_export.dart";
import "package:intl/intl.dart";

class AdminsSection extends StatefulWidget {
  const AdminsSection({super.key});

  @override
  State<AdminsSection> createState() => _AdminsSectionState();
}

class _AdminsSectionState extends State<AdminsSection> {
  bool _isLoading = true;
  bool _isAddingAdmin = false;
  bool _isDeletingAdmin = false;
  String? _deletingEmail;
  List<User> _admins = [];
  String? _error;

  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _ninController = TextEditingController();
  DateTime? _selectedDob;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _firstNameController.dispose();
    _lastNameController.dispose();
    _phoneController.dispose();
    _ninController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _loadAdmins();
  }

  Future<void> _loadAdmins() async {
    try {
      setState(() {
        _isLoading = true;
        _error = null;
      });

      // Join user table with admins table to get actual admins
      final response = await supabase
          .from("user")
          .select()
          .eq('is_admin', true)
          .order("created_at");

      if (!mounted) return;

      setState(() {
        _admins =
            (response as List).map((user) => User.fromJson(user)).toList();
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _deleteAdmin(String email) async {
    try {
      setState(() {
        _isDeletingAdmin = true;
        _deletingEmail = email;
      });

      // Delete from user table (should cascade to admins table)
      await supabase.from("user").delete().eq("email", email);
      await supabase.from("admins").delete().eq("user_email", email);
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Admin deleted successfully")),
      );

      _loadAdmins();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Error deleting admin: ${error.toString()}"),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isDeletingAdmin = false;
          _deletingEmail = null;
        });
      }
    }
  }

  Future<void> _addAdmin() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedDob == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Please select date of birth"),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      _isAddingAdmin = true;
    });

    try {
      // Show loading indicator
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (BuildContext context) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        },
      );

      // 1. Create user in auth.users first
      final authResponse = await supabase.auth.signUp(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );

      if (authResponse.user == null) {
        throw Exception("Failed to create user in auth");
      }

      // 2. Create user in user table with admin flag
      await supabase.from("user").insert({
        "first_name": _firstNameController.text.trim(),
        "last_name": _lastNameController.text.trim(),
        "email": _emailController.text.trim(),
        "phone_number": _phoneController.text.trim(),
        "dob": _selectedDob!.toIso8601String(),
        "nin": _ninController.text.trim(),
        "is_admin": true, // Set admin flag
      });

      // 3. Create admin record linking via email and storing auth UUID
      await supabase.from("admins").insert({
        "user_email":
            _emailController.text.trim(), // Link to user table via email
        "user_id": authResponse.user!.id, // Store auth UUID
      });

      if (!mounted) return;

      // Pop loading dialog
      Navigator.of(context).pop();

      // Clear form fields
      _emailController.clear();
      _passwordController.clear();
      _firstNameController.clear();
      _lastNameController.clear();
      _phoneController.clear();
      _ninController.clear();
      _selectedDob = null;

      // Close add admin dialog
      Navigator.of(context).pop();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Admin added successfully")),
      );

      _loadAdmins();
    } catch (error) {
      if (!mounted) return;
      // Pop loading dialog if error occurs
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Error adding admin: ${error.toString()}"),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isAddingAdmin = false;
        });
      }
    }
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDob ??
          DateTime.now().subtract(const Duration(days: 365 * 18)),
      firstDate: DateTime(1900),
      lastDate: DateTime.now().subtract(const Duration(days: 365 * 18)),
    );
    if (picked != null && picked != _selectedDob) {
      setState(() {
        _selectedDob = picked;
      });
    }
  }

  Future<void> _exportToPdf() async {
    final dateFormat = DateFormat('MMM dd, yyyy HH:mm');
    final headers = ["Full Name", "Email", "Phone", "Created At"];
    final data = _admins.map((admin) {
      return [
        "${admin.firstName} ${admin.lastName}",
        admin.email,
        admin.phoneNumber,
        dateFormat.format(DateTime.parse(admin.createdAt ?? '')),
      ];
    }).toList();

    await PdfExportUtil.exportToPdf(
      title: "Gomates Report",
      headers: headers,
      data: data,
    );
  }

  void _showAddAdminDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Add Admin"),
        content: SizedBox(
          width: 500,
          child: SingleChildScrollView(
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _firstNameController,
                          decoration: const InputDecoration(
                            labelText: "First Name",
                            border: OutlineInputBorder(),
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return "Please enter first name";
                            }
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: TextFormField(
                          controller: _lastNameController,
                          decoration: const InputDecoration(
                            labelText: "Last Name",
                            border: OutlineInputBorder(),
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return "Please enter last name";
                            }
                            return null;
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _emailController,
                    decoration: const InputDecoration(
                      labelText: "Email",
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return "Please enter email";
                      }
                      if (!value.contains("@")) {
                        return "Please enter a valid email";
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _phoneController,
                    decoration: const InputDecoration(
                      labelText: "Phone Number",
                      border: OutlineInputBorder(),
                      prefixText: "+256 ",
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return "Please enter phone number";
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
                      helperText: "Must be at least 6 characters",
                    ),
                    obscureText: true,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return "Please enter password";
                      }
                      if (value.length < 6) {
                        return "Password must be at least 6 characters";
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _ninController,
                    decoration: const InputDecoration(
                      labelText: "NIN (Optional)",
                      border: OutlineInputBorder(),
                      helperText: "National Identification Number",
                    ),
                  ),
                  const SizedBox(height: 16),
                  InkWell(
                    onTap: () => _selectDate(context),
                    child: InputDecorator(
                      decoration: InputDecoration(
                        border: const OutlineInputBorder(),
                        labelText: "Date of Birth",
                        errorText: _selectedDob == null
                            ? "Please select date of birth"
                            : null,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            _selectedDob == null
                                ? "Select Date"
                                : DateFormat('MMMM d, yyyy')
                                    .format(_selectedDob!),
                            style: TextStyle(
                              color: _selectedDob == null ? Colors.grey : null,
                            ),
                          ),
                          const Icon(Icons.calendar_today),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed:
                _isAddingAdmin ? null : () => Navigator.of(context).pop(),
            child: const Text("Cancel"),
          ),
          SizedBox(
            width: 120,
            child: ElevatedButton(
              onPressed: _isAddingAdmin ? null : _addAdmin,
              child: _isAddingAdmin
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                      ),
                    )
                  : const Text("Add Admin"),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Admins"),
        actions: [
          IconButton(
            icon: const Icon(Icons.print),
            onPressed: _exportToPdf,
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadAdmins,
          ),
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: _showAddAdminDialog,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        "Error: $_error",
                        style: const TextStyle(color: Colors.red),
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: _loadAdmins,
                        child: const Text("Retry"),
                      ),
                    ],
                  ),
                )
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "All Admins",
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 24),
                      PaginatedDataTable(
                        columns: const [
                          DataColumn(label: Text("Full Name")),
                          DataColumn(label: Text("Email")),
                          DataColumn(label: Text("Phone")),
                          DataColumn(label: Text("Created At")),
                          DataColumn(label: Text("Actions")),
                        ],
                        source: _AdminsDataSource(
                          admins: _admins,
                          isDeletingAdmin: _isDeletingAdmin,
                          deletingEmail: _deletingEmail,
                          onDelete: (email) async {
                            final confirmed = await showDialog<bool>(
                              context: context,
                              builder: (context) => AlertDialog(
                                title: const Text("Delete Admin"),
                                content: Text(
                                  "Are you sure you want to delete the admin with email: $email? This action cannot be undone.",
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () =>
                                        Navigator.of(context).pop(false),
                                    child: const Text("Cancel"),
                                  ),
                                  TextButton(
                                    onPressed: () =>
                                        Navigator.of(context).pop(true),
                                    child: const Text(
                                      "Delete",
                                      style: TextStyle(color: Colors.red),
                                    ),
                                  ),
                                ],
                              ),
                            );

                            if (confirmed == true) {
                              await _deleteAdmin(email);
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                ),
    );
  }
}

class _AdminsDataSource extends DataTableSource {
  final List<User> admins;
  final bool isDeletingAdmin;
  final String? deletingEmail;
  final Function(String) onDelete;

  _AdminsDataSource({
    required this.admins,
    required this.isDeletingAdmin,
    required this.deletingEmail,
    required this.onDelete,
  });

  @override
  DataRow? getRow(int index) {
    if (index >= admins.length) return null;
    final admin = admins[index];
    final isDeleting = isDeletingAdmin && deletingEmail == admin.email;

    return DataRow(
      cells: [
        DataCell(Text("${admin.firstName} ${admin.lastName}")),
        DataCell(Text(admin.email)),
        DataCell(Text(admin.phoneNumber)),
        DataCell(Text(admin.createdAt ?? "N/A")),
        admin.email.contains("admin")
            ? const DataCell(SizedBox.shrink())
            : DataCell(
                isDeleting
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                        ),
                      )
                    : IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () => onDelete(admin.email),
                      ),
              ),
      ],
    );
  }

  @override
  bool get isRowCountApproximate => false;

  @override
  int get rowCount => admins.length;

  @override
  int get selectedRowCount => 0;
}
