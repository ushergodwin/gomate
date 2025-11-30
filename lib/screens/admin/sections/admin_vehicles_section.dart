import 'package:flutter/material.dart';
import 'package:gomate/models/models.dart';
import 'package:gomate/repositories/admin_repository.dart';
import 'package:gomate/screens/admin/sections/admin_add_vehicle_screen.dart';
import 'package:gomate/screens/admin/sections/admin_edit_vehicle_screen.dart';
import 'package:gomate/utils/pdf_export.dart';

class AdminVehiclesSection extends StatefulWidget {
  const AdminVehiclesSection({super.key});

  @override
  State<AdminVehiclesSection> createState() => _AdminVehiclesSectionState();
}

class _AdminVehiclesSectionState extends State<AdminVehiclesSection> {
  final _adminRepository = AdminRepository();
  List<DriverVehicle> _vehicles = [];
  bool _isLoading = true;
  bool _isDeletingVehicle = false;
  int? _deletingVehicleId;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadVehicles();
  }

  Future<void> _loadVehicles() async {
    try {
      setState(() {
        _isLoading = true;
        _error = null;
      });

      final vehicles = await _adminRepository.getAllVehicles();

      if (!mounted) return;

      setState(() {
        _vehicles = vehicles;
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

  Future<void> _deleteVehicle(int vehicleId) async {
    try {
      setState(() {
        _isDeletingVehicle = true;
        _deletingVehicleId = vehicleId;
      });

      await _adminRepository.deleteVehicle(vehicleId);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Vehicle deleted successfully")),
      );

      _loadVehicles();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Error deleting vehicle: ${error.toString()}"),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isDeletingVehicle = false;
          _deletingVehicleId = null;
        });
      }
    }
  }

  Future<void> _exportToPdf() async {
    final headers = ["Vehicle Name", "Registration No", "Driver", "Picture"];
    final data = _vehicles.map((vehicle) {
      final driver = vehicle.driver?.user;
      return [
        vehicle.vehicleName,
        vehicle.vehicleRegNo,
        driver != null ? "${driver.firstName} ${driver.lastName}" : "N/A",
        vehicle.vehiclePicture ?? "No picture",
      ];
    }).toList();

    await PdfExportUtil.exportToPdf(
      title: "GoMate Vehicles Report",
      headers: headers,
      data: data,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              "Error loading vehicles: $_error",
              style: const TextStyle(color: Colors.red),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _loadVehicles,
              child: const Text("Retry"),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                "Vehicles",
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Row(
                children: [
                  ElevatedButton.icon(
                    onPressed: _exportToPdf,
                    icon: const Icon(Icons.download),
                    label: const Text("Export PDF"),
                  ),
                  const SizedBox(width: 16),
                  ElevatedButton.icon(
                    onPressed: () async {
                      final result = await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const AdminAddVehicleScreen(),
                        ),
                      );
                      if (result == true) {
                        _loadVehicles();
                      }
                    },
                    icon: const Icon(Icons.add),
                    label: const Text("Add Vehicle"),
                  ),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: PaginatedDataTable(
              columns: const [
                DataColumn(label: Text("Vehicle Name")),
                DataColumn(label: Text("Registration No")),
                DataColumn(label: Text("Driver")),
                DataColumn(label: Text("Picture")),
                DataColumn(label: Text("Actions")),
              ],
              source: _VehiclesDataSource(
                vehicles: _vehicles,
                isDeletingVehicle: _isDeletingVehicle,
                deletingVehicleId: _deletingVehicleId,
                onDelete: _deleteVehicle,
                onEdit: (vehicle) async {
                  final result = await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) =>
                          AdminEditVehicleScreen(vehicle: vehicle),
                    ),
                  );
                  if (result == true) {
                    _loadVehicles();
                  }
                },
              ),
              rowsPerPage: 10,
            ),
          ),
        ),
      ],
    );
  }
}

class _VehiclesDataSource extends DataTableSource {
  final List<DriverVehicle> vehicles;
  final bool isDeletingVehicle;
  final int? deletingVehicleId;
  final Function(int) onDelete;
  final Function(DriverVehicle) onEdit;

  _VehiclesDataSource({
    required this.vehicles,
    required this.isDeletingVehicle,
    required this.deletingVehicleId,
    required this.onDelete,
    required this.onEdit,
  });

  @override
  DataRow? getRow(int index) {
    if (index >= vehicles.length) return null;
    final vehicle = vehicles[index];
    final isDeleting = isDeletingVehicle && deletingVehicleId == vehicle.id;
    final driver = vehicle.driver?.user;

    return DataRow(
      cells: [
        DataCell(Text(vehicle.vehicleName)),
        DataCell(Text(vehicle.vehicleRegNo)),
        DataCell(Text(
            driver != null ? "${driver.firstName} ${driver.lastName}" : "N/A")),
        DataCell(vehicle.vehiclePicture != null
            ? Image.network(
                vehicle.vehiclePicture!,
                height: 50,
                width: 50,
                fit: BoxFit.cover,
              )
            : const Text("No picture")),
        DataCell(
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: const Icon(Icons.edit, color: Colors.blue),
                onPressed: isDeleting ? null : () => onEdit(vehicle),
              ),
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
                      onPressed: () => onDelete(vehicle.id),
                    ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  bool get isRowCountApproximate => false;

  @override
  int get rowCount => vehicles.length;

  @override
  int get selectedRowCount => 0;
}
