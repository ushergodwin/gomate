import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:gomate/models/models.dart';
import 'package:gomate/repositories/vehicle_repository.dart';
import 'package:flutter/foundation.dart';
import 'dart:io';
import 'package:gomate/config/theme.dart';

class EditVehicleScreen extends StatefulWidget {
  final DriverVehicle vehicle;

  const EditVehicleScreen({super.key, required this.vehicle});

  @override
  State<EditVehicleScreen> createState() => _EditVehicleScreenState();
}

class _EditVehicleScreenState extends State<EditVehicleScreen> {
  final _formKey = GlobalKey<FormState>();
  late String _vehicleName;
  late String _vehicleRegNo;
  XFile? _vehiclePicture; // To hold the selected image
  bool _isLoading = false; // Loading state

  @override
  void initState() {
    super.initState();
    _vehicleName = widget.vehicle.vehicleName;
    _vehicleRegNo = widget.vehicle.vehicleRegNo;
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);

    if (pickedFile != null) {
      setState(() {
        _vehiclePicture = pickedFile;
      });
    }
  }

  Future<void> _updateVehicle() async {
    if (_formKey.currentState!.validate()) {
      _formKey.currentState!.save();
      setState(() {
        _isLoading = true; // Start loading
      });

      try {
        final repository = VehicleRepository();
        String? pictureUrl;

        if (_vehiclePicture != null) {
          // Upload the new image and get the URL
          final fileExt = _vehiclePicture!.path.split('.').last;
          final fileName =
              'vehicle_${DateTime.now().millisecondsSinceEpoch}.$fileExt';
          await repository.uploadVehiclePicture(fileName, _vehiclePicture!);
          pictureUrl = repository.getPublicUrl(fileName);
        }

        await repository.updateVehicle(
          widget.vehicle.copyWith(
            vehicleName: _vehicleName,
            vehicleRegNo: _vehicleRegNo,
            vehiclePicture: pictureUrl ?? widget.vehicle.vehiclePicture,
          ),
        );

        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Vehicle updated successfully!"),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context, true); // Return true to indicate success
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Error updating vehicle: $e"),
            backgroundColor: Colors.red,
          ),
        );
      } finally {
        setState(() {
          _isLoading = false; // Stop loading
        });
      }
    }
  }

  Widget _buildImagePreview() {
    if (_vehiclePicture != null) {
      // Handle displaying images differently depending on platform
      if (kIsWeb) {
        // For web, use network image with the file path
        return Image.network(
          _vehiclePicture!.path,
          height: 200,
          width: double.infinity,
          fit: BoxFit.cover,
        );
      } else {
        // For mobile, use File to display the image
        return Image.file(
          File(_vehiclePicture!.path),
          height: 200,
          width: double.infinity,
          fit: BoxFit.cover,
        );
      }
    } else if (widget.vehicle.vehiclePicture != null) {
      return Image.network(
        widget.vehicle.vehiclePicture!,
        height: 200,
        width: double.infinity,
        fit: BoxFit.cover,
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return Container(
            height: 200,
            width: double.infinity,
            color: Colors.grey[100],
            child: Center(
              child: CircularProgressIndicator(
                value: loadingProgress.expectedTotalBytes != null
                    ? loadingProgress.cumulativeBytesLoaded /
                        loadingProgress.expectedTotalBytes!
                    : null,
              ),
            ),
          );
        },
        errorBuilder: (context, error, stackTrace) {
          return Container(
            height: 200,
            width: double.infinity,
            color: Colors.grey[100],
            child: const Icon(
              Icons.error_outline,
              size: 50,
              color: Colors.red,
            ),
          );
        },
      );
    } else {
      return Container(
        height: 200,
        width: double.infinity,
        color: Colors.grey[100],
        child: const Icon(
          Icons.image,
          size: 50,
          color: Colors.grey,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Edit Vehicle"),
        elevation: 0,
      ),
      body: Form(
        key: _formKey,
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
                      Icons.edit_road,
                      size: 48,
                      color: AppTheme.primaryOrange,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      "Update Vehicle Details",
                      style:
                          Theme.of(context).textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      "Make changes to your vehicle information",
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
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Vehicle Picture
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
                            const Row(
                              children: [
                                Icon(Icons.photo_camera,
                                    color: AppTheme.primaryOrange),
                                SizedBox(width: 8),
                                Text(
                                  "Vehicle Picture",
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: _buildImagePreview(),
                            ),
                            const SizedBox(height: 16),
                            Center(
                              child: ElevatedButton.icon(
                                onPressed: _pickImage,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppTheme.primaryOrange,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 16, vertical: 12),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                                icon: const Icon(Icons.photo_camera),
                                label: const Text("Change Picture"),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Vehicle Details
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
                            const Row(
                              children: [
                                Icon(Icons.directions_car,
                                    color: AppTheme.primaryOrange),
                                SizedBox(width: 8),
                                Text(
                                  "Vehicle Details",
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              initialValue: _vehicleName,
                              decoration: InputDecoration(
                                labelText: "Vehicle Name",
                                hintText: "e.g. Toyota Corolla",
                                prefixIcon: const Icon(Icons.drive_eta),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                filled: true,
                                fillColor: Colors.grey[50],
                              ),
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return "Please enter vehicle name";
                                }
                                return null;
                              },
                              onSaved: (value) {
                                _vehicleName = value!;
                              },
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              initialValue: _vehicleRegNo,
                              decoration: InputDecoration(
                                labelText: "Registration Number",
                                hintText: "e.g. UAX 123K",
                                prefixIcon: const Icon(Icons.credit_card),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                filled: true,
                                fillColor: Colors.grey[50],
                              ),
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return "Please enter registration number";
                                }
                                return null;
                              },
                              onSaved: (value) {
                                _vehicleRegNo = value!;
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Save Button
                    ElevatedButton(
                      onPressed: _isLoading ? null : _updateVehicle,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryOrange,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        elevation: 2,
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
                          : const Text(
                              "SAVE CHANGES",
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
