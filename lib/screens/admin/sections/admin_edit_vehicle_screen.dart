import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:gomate/models/models.dart';
import 'package:gomate/repositories/admin_repository.dart';
import 'package:flutter/foundation.dart';
import 'dart:io';

class AdminEditVehicleScreen extends StatefulWidget {
  final DriverVehicle vehicle;

  const AdminEditVehicleScreen({
    super.key,
    required this.vehicle,
  });

  @override
  State<AdminEditVehicleScreen> createState() => _AdminEditVehicleScreenState();
}

class _AdminEditVehicleScreenState extends State<AdminEditVehicleScreen> {
  final _formKey = GlobalKey<FormState>();
  final _vehicleNameController = TextEditingController();
  final _vehicleRegNoController = TextEditingController();
  final _adminRepository = AdminRepository();
  XFile? _vehicleImage;
  User? _selectedDriver;
  List<User> _drivers = [];
  bool _isLoading = false;
  bool _isLoadingDrivers = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _vehicleNameController.text = widget.vehicle.vehicleName;
    _vehicleRegNoController.text = widget.vehicle.vehicleRegNo;
    _loadDrivers();
  }

  @override
  void dispose() {
    _vehicleNameController.dispose();
    _vehicleRegNoController.dispose();
    super.dispose();
  }

  Future<void> _loadDrivers() async {
    try {
      setState(() {
        _isLoadingDrivers = true;
        _error = null;
      });

      final users = await _adminRepository.getAllUsers();
      final drivers = users.where((user) => user.driver != null).toList();

      if (!mounted) return;

      setState(() {
        _drivers = drivers;
        _selectedDriver = drivers.firstWhere(
          (driver) => driver.id == widget.vehicle.driver?.id,
          orElse: () => drivers.first,
        );
        _isLoadingDrivers = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _isLoadingDrivers = false;
      });
    }
  }

  Future<void> _pickImage() async {
    try {
      final picker = ImagePicker();
      final pickedFile = await picker.pickImage(source: ImageSource.gallery);

      if (pickedFile != null) {
        setState(() {
          _vehicleImage = pickedFile;
        });
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Error picking image: ${error.toString()}"),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _updateVehicle() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedDriver == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Please select a driver"),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    try {
      setState(() {
        _isLoading = true;
        _error = null;
      });

      await _adminRepository.updateVehicle(
        vehicleId: widget.vehicle.id,
        driverId: _selectedDriver!.id,
        vehicleName: _vehicleNameController.text,
        vehicleRegNo: _vehicleRegNoController.text,
        vehiclePicture: _vehicleImage,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Vehicle updated successfully")),
      );

      Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Error updating vehicle: ${error.toString()}"),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Widget _buildImagePreview() {
    if (_vehicleImage != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: kIsWeb
            ? Image.network(
                _vehicleImage!.path,
                height: 200,
                width: double.infinity,
                fit: BoxFit.cover,
              )
            : Image.file(
                File(_vehicleImage!.path),
                height: 200,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
      );
    }

    if (widget.vehicle.vehiclePicture != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Image.network(
          widget.vehicle.vehiclePicture!,
          height: 200,
          width: double.infinity,
          fit: BoxFit.cover,
        ),
      );
    }

    return Container(
      height: 200,
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.grey[200],
        borderRadius: BorderRadius.circular(8),
      ),
      child: const Center(
        child: Icon(
          Icons.add_photo_alternate,
          size: 50,
          color: Colors.grey,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Edit Vehicle"),
      ),
      body: _isLoadingDrivers
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        "Error loading drivers: $_error",
                        style: const TextStyle(color: Colors.red),
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: _loadDrivers,
                        child: const Text("Retry"),
                      ),
                    ],
                  ),
                )
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  "Vehicle Picture",
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                _buildImagePreview(),
                                const SizedBox(height: 16),
                                SizedBox(
                                  width: double.infinity,
                                  child: ElevatedButton.icon(
                                    onPressed: _pickImage,
                                    icon: const Icon(Icons.add_photo_alternate),
                                    label: const Text("Change Picture"),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  "Vehicle Details",
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                DropdownButtonFormField<User>(
                                  initialValue: _selectedDriver,
                                  decoration: const InputDecoration(
                                    labelText: "Driver",
                                    border: OutlineInputBorder(),
                                  ),
                                  items: _drivers.map((driver) {
                                    return DropdownMenuItem(
                                      value: driver,
                                      child: Text(
                                          "${driver.firstName} ${driver.lastName}"),
                                    );
                                  }).toList(),
                                  onChanged: (value) {
                                    setState(() {
                                      _selectedDriver = value;
                                    });
                                  },
                                  validator: (value) {
                                    if (value == null) {
                                      return "Please select a driver";
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 16),
                                TextFormField(
                                  controller: _vehicleNameController,
                                  decoration: const InputDecoration(
                                    labelText: "Vehicle Name",
                                    border: OutlineInputBorder(),
                                  ),
                                  validator: (value) {
                                    if (value == null || value.isEmpty) {
                                      return "Please enter vehicle name";
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 16),
                                TextFormField(
                                  controller: _vehicleRegNoController,
                                  decoration: const InputDecoration(
                                    labelText: "Registration Number",
                                    border: OutlineInputBorder(),
                                  ),
                                  validator: (value) {
                                    if (value == null || value.isEmpty) {
                                      return "Please enter registration number";
                                    }
                                    return null;
                                  },
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: _isLoading ? null : _updateVehicle,
                            child: _isLoading
                                ? const SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Text("Update Vehicle"),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
    );
  }
}
