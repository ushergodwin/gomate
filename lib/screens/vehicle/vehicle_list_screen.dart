import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:gomate/models/models.dart';
import 'package:gomate/repositories/vehicle_repository.dart';

class VehicleListScreen extends StatefulWidget {
  final int driverId;

  const VehicleListScreen({
    super.key,
    required this.driverId,
  });

  @override
  State<VehicleListScreen> createState() => _VehicleListScreenState();
}

class _VehicleListScreenState extends State<VehicleListScreen> {
  List<DriverVehicle> _vehicles = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadVehicles();
  }

  Future<void> _loadVehicles() async {
    if (mounted) {
      setState(() => _isLoading = true);
    }
    try {
      final repository = VehicleRepository();
      final vehicles = await repository.getVehiclesByDriverId(widget.driverId);

      if (mounted) {
        setState(() => _vehicles = vehicles);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error loading vehicles: $e")),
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
    return Scaffold(
      appBar: AppBar(
        title: const Text("My Vehicles"),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadVehicles,
              child: _vehicles.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text(
                            "No vehicles found",
                            style: TextStyle(fontSize: 18),
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton.icon(
                            onPressed: () {
                              context
                                  .push('/vehicles/add')
                                  .then((_) => _loadVehicles());
                            },
                            icon: const Icon(Icons.add),
                            label: const Text("Add Vehicle"),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _vehicles.length,
                      itemBuilder: (context, index) {
                        final vehicle = _vehicles[index];
                        return Card(
                          margin: const EdgeInsets.only(bottom: 16),
                          child: Column(
                            children: [
                              vehicle.vehiclePicture != null
                                  ? Image.network(
                                      vehicle.vehiclePicture!,
                                      height: 200,
                                      width: double.infinity,
                                      fit: BoxFit.cover,
                                    )
                                  : Container(),
                              Padding(
                                padding: const EdgeInsets.all(16),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            vehicle.vehicleName,
                                            style: const TextStyle(
                                              fontSize: 18,
                                              fontWeight: FontWeight.bold,
                                            ),
                                            softWrap: true,
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            vehicle.vehicleRegNo,
                                            style: TextStyle(
                                              fontSize: 14,
                                              color: Colors.grey[600],
                                            ),
                                            softWrap: true,
                                          ),
                                        ],
                                      ),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.edit),
                                      onPressed: () {
                                        context
                                            .push('/vehicles/edit/${vehicle.id}',
                                                extra: vehicle)
                                            .then((_) => _loadVehicles());
                                      },
                                      style: ButtonStyle(
                                        iconColor: WidgetStateProperty.all(
                                            Theme.of(context).primaryColor),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          context.push('/vehicles/add').then((_) => _loadVehicles());
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}
