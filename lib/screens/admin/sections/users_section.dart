import "package:flutter/material.dart";
import "package:gomate/config/supabase_client.dart";
import "package:gomate/models/models.dart";
import "package:gomate/repositories/auth_repository.dart";
import "package:gomate/utils/pdf_export.dart";

class UsersSection extends StatefulWidget {
  const UsersSection({super.key});

  @override
  State<UsersSection> createState() => _UsersSectionState();
}

class _UsersSectionState extends State<UsersSection> {
  bool _isLoading = true;
  bool _isDeletingUser = false;
  String? _deletingUserId;
  List<User> _users = [];
  Map<int, bool> _driverStatus = {};
  Map<int, double> _userRatings = {};
  String? _error;
  String _selectedRole = "All";
  final _authRepository = AuthRepository();

  @override
  void initState() {
    super.initState();
    _loadUsers();
  }

  Future<void> _loadUsers() async {
    try {
      setState(() {
        _isLoading = true;
        _error = null;
      });

      final response = await supabase
          .from("user")
          .select()
          .not('is_admin', 'eq', true)
          .order("created_at");

      if (!mounted) return;

      final users =
          (response as List).map((user) => User.fromJson(user)).toList();

      // Pre-fetch driver status and ratings for all users
      final driverStatus = <int, bool>{};
      final userRatings = <int, double>{};

      await Future.wait(
        users.map((user) async {
          driverStatus[user.id] = await _authRepository.isDriver(user.id);

          // Fetch ratings based on user type
          if (driverStatus[user.id] == true) {
            final driver = await _authRepository.getDriver(user.id);
            if (driver != null) {
              userRatings[user.id] = driver.rating?.toDouble() ?? 0.0;
            }
          } else {
            final passenger = await _authRepository.getPassenger(user.id);
            if (passenger != null) {
              userRatings[user.id] = passenger.rating ?? 0.0;
            }
          }
        }),
      );

      if (!mounted) return;

      setState(() {
        _users = users;
        _driverStatus = driverStatus;
        _userRatings = userRatings;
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

  Future<void> _deleteUser(String userId) async {
    try {
      setState(() {
        _isDeletingUser = true;
        _deletingUserId = userId;
      });

      await supabase.from("user").delete().eq("id", userId);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("User deleted successfully")),
      );

      _loadUsers();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Error deleting user: ${error.toString()}"),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isDeletingUser = false;
          _deletingUserId = null;
        });
      }
    }
  }

  List<User> get _filteredUsers {
    switch (_selectedRole) {
      case "Drivers":
        return _users.where((user) => _driverStatus[user.id] ?? false).toList();
      case "Passengers":
        return _users
            .where((user) => !(_driverStatus[user.id] ?? false))
            .toList();
      default:
        return _users;
    }
  }

  Future<void> _exportToPdf() async {
    final headers = ["Name", "Email", "Phone", "Role", "Rating"];
    final data = _filteredUsers.map((user) {
      final isDriver = _driverStatus[user.id] ?? false;
      final rating = _userRatings[user.id] ?? 0.0;
      return [
        "${user.firstName} ${user.lastName}",
        user.email,
        user.phoneNumber,
        isDriver ? "Driver" : "Passenger",
        rating.toStringAsFixed(1),
      ];
    }).toList();

    await PdfExportUtil.exportToPdf(
      title: "GoMate Users Report",
      subtitle: "Filter: $_selectedRole",
      headers: headers,
      data: data,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Users"),
        actions: [
          IconButton(
            icon: const Icon(Icons.print),
            onPressed: _exportToPdf,
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadUsers,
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
                        onPressed: _loadUsers,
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
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            "All Users",
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          DropdownButton<String>(
                            value: _selectedRole,
                            items: const [
                              DropdownMenuItem(
                                value: "All",
                                child: Text("All Users"),
                              ),
                              DropdownMenuItem(
                                value: "Drivers",
                                child: Text("Drivers Only"),
                              ),
                              DropdownMenuItem(
                                value: "Passengers",
                                child: Text("Passengers Only"),
                              ),
                            ],
                            onChanged: (value) {
                              if (value != null) {
                                setState(() {
                                  _selectedRole = value;
                                });
                              }
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      PaginatedDataTable(
                        columns: const [
                          DataColumn(label: Text("Name")),
                          DataColumn(label: Text("Email")),
                          DataColumn(label: Text("Phone")),
                          DataColumn(label: Text("Role")),
                          DataColumn(label: Text("Rating")),
                          DataColumn(label: Text("Actions")),
                        ],
                        source: _UsersDataSource(
                          users: _filteredUsers,
                          driverStatus: _driverStatus,
                          userRatings: _userRatings,
                          isDeletingUser: _isDeletingUser,
                          deletingUserId: _deletingUserId,
                          onDelete: (userId) async {
                            final confirmed = await showDialog<bool>(
                              context: context,
                              builder: (context) => AlertDialog(
                                title: const Text("Delete User"),
                                content: const Text(
                                  "Are you sure you want to delete this user? This action cannot be undone.",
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
                              await _deleteUser(userId);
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

class _UsersDataSource extends DataTableSource {
  final List<User> users;
  final Map<int, bool> driverStatus;
  final Map<int, double> userRatings;
  final bool isDeletingUser;
  final String? deletingUserId;
  final Function(String) onDelete;

  _UsersDataSource({
    required this.users,
    required this.driverStatus,
    required this.userRatings,
    required this.isDeletingUser,
    required this.deletingUserId,
    required this.onDelete,
  });

  @override
  DataRow? getRow(int index) {
    if (index >= users.length) return null;
    final user = users[index];
    final isDriver = driverStatus[user.id] ?? false;
    final isDeleting = isDeletingUser && int.parse(deletingUserId!) == user.id;
    final rating = userRatings[user.id] ?? 0.0;

    return DataRow(
      cells: [
        DataCell(Text("${user.firstName} ${user.lastName}")),
        DataCell(Text(user.email)),
        DataCell(Text(user.phoneNumber)),
        DataCell(Text(isDriver ? "Driver" : "Passenger")),
        DataCell(
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ...List.generate(5, (index) {
                return Icon(
                  index < rating.floor()
                      ? Icons.star
                      : index < rating
                          ? Icons.star_half
                          : Icons.star_border,
                  color: Colors.amber,
                  size: 20,
                );
              }),
              const SizedBox(width: 4),
              Text(
                rating.toStringAsFixed(1),
                style: const TextStyle(fontSize: 12),
              ),
            ],
          ),
        ),
        DataCell(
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
                  onPressed: () => onDelete(user.id.toString()),
                ),
        ),
      ],
    );
  }

  @override
  bool get isRowCountApproximate => false;

  @override
  int get rowCount => users.length;

  @override
  int get selectedRowCount => 0;
}
