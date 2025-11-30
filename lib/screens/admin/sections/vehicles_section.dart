import "package:flutter/material.dart";
import "package:gomate/config/supabase_client.dart";
import "package:gomate/models/models.dart";
import "package:gomate/utils/pdf_export.dart";

class VehiclesSection extends StatefulWidget {
  const VehiclesSection({super.key});

  @override
  State<VehiclesSection> createState() => _VehiclesSectionState();
}

class _VehiclesSectionState extends State<VehiclesSection> {
  bool _isLoading = true;
  bool _isDeletingVehicle = false;
  int? _deletingVehicleId;
  List<DriverVehicle> _vehicles = [];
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

      final response = await supabase.from("driver_vehicle").select("""
            *,
            driver:driver_id(*,
              user:user_id(*)
            )
          """).order("created_at");

      if (!mounted) return;

      setState(() {
        _vehicles = (response as List)
            .map((vehicle) => DriverVehicle.fromJson(vehicle))
            .toList();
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

      await supabase.from("driver_vehicle").delete().eq("id", vehicleId);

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
    final headers = ["Vehicle Name", "Registration No", "Picture"];
    final data = _vehicles.map((vehicle) {
      return [
        vehicle.vehicleName,
        vehicle.vehicleRegNo,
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
    return Scaffold(
      appBar: AppBar(
        title: const Text("Vehicles"),
        actions: [
          IconButton(
            icon: const Icon(Icons.print),
            onPressed: _exportToPdf,
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadVehicles,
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
                        onPressed: _loadVehicles,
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
                        "All Vehicles",
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 24),
                      PaginatedDataTable(
                        columns: const [
                          DataColumn(label: Text("Vehicle Name")),
                          DataColumn(label: Text("Registration No")),
                          DataColumn(label: Text("Picture")),
                          DataColumn(label: Text("Actions")),
                        ],
                        source: _VehiclesDataSource(
                          vehicles: _vehicles,
                          isDeletingVehicle: _isDeletingVehicle,
                          deletingVehicleId: _deletingVehicleId,
                          onDelete: (vehicleId) async {
                            final confirmed = await showDialog<bool>(
                              context: context,
                              builder: (context) => AlertDialog(
                                title: const Text("Delete Vehicle"),
                                content: const Text(
                                  "Are you sure you want to delete this vehicle? This action cannot be undone.",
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
                              await _deleteVehicle(vehicleId);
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

class _VehiclesDataSource extends DataTableSource {
  final List<DriverVehicle> vehicles;
  final bool isDeletingVehicle;
  final int? deletingVehicleId;
  final Function(int) onDelete;

  _VehiclesDataSource({
    required this.vehicles,
    required this.isDeletingVehicle,
    required this.deletingVehicleId,
    required this.onDelete,
  });

  @override
  DataRow? getRow(int index) {
    if (index >= vehicles.length) return null;
    final vehicle = vehicles[index];
    final isDeleting = isDeletingVehicle && deletingVehicleId == vehicle.id;

    return DataRow(
      cells: [
        DataCell(Text(vehicle.vehicleName)),
        DataCell(Text(vehicle.vehicleRegNo)),
        DataCell(vehicle.vehiclePicture != null
            ? Image.network(
                vehicle.vehiclePicture!,
                height: 50,
                width: 50,
                fit: BoxFit.cover,
              )
            : const Text("No picture")),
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
                  onPressed: () => onDelete(vehicle.id),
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
