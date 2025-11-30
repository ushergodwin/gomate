import 'package:flutter/material.dart';
import 'package:gomate/models/models.dart';
import 'package:gomate/repositories/trip_repository.dart';
import 'package:gomate/repositories/vehicle_repository.dart';
import 'package:gomate/widgets/location_picker.dart';
import 'package:intl/intl.dart';
import 'package:go_router/go_router.dart';
import 'package:gomate/config/theme.dart';

class AddTripScreen extends StatefulWidget {
  final int driverId;

  const AddTripScreen({
    super.key,
    required this.driverId,
  });

  @override
  State<AddTripScreen> createState() => _AddTripScreenState();
}

class _AddTripScreenState extends State<AddTripScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  DriverVehicle? _selectedVehicle;
  List<DriverVehicle> _vehicles = [];
  bool _isLoading = false;
  bool _isLoadingVehicles = true;

  // Location data
  String? _origin;
  String? _destination;
  double? _originLat;
  double? _originLng;
  double? _destinationLat;
  double? _destinationLng;

  // Time data
  DateTime? _departure;
  DateTime? _startTime;

  // Focus nodes for location fields
  final FocusNode _originFocusNode = FocusNode();
  final FocusNode _destinationFocusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _loadVehicles();
  }

  @override
  void dispose() {
    _amountController.dispose();
    _originFocusNode.dispose(); // Dispose of the origin focus node
    _destinationFocusNode.dispose(); // Dispose of the destination focus node
    super.dispose();
  }

  Future<void> _loadVehicles() async {
    setState(() => _isLoadingVehicles = true);

    final repository = VehicleRepository();
    final vehicles = await repository.getVehiclesByDriverId(widget.driverId);
    if (mounted) {
      setState(() {
        _vehicles = vehicles;
        if (vehicles.isNotEmpty) {
          _selectedVehicle = vehicles.first;
        }
        _isLoadingVehicles = false;
      });
    }
  }

  Future<void> _createTrip() async {
    if (!_formKey.currentState!.validate() ||
        _origin == null ||
        _destination == null ||
        _departure == null ||
        _startTime == null ||
        _selectedVehicle == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Please fill all required fields"),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (mounted) {
      setState(() => _isLoading = true);
    }

    try {
      final repository = TripRepository();
      final trip = await repository.createTrip(
        driverId: widget.driverId,
        vehicleId: _selectedVehicle!.id,
        origin: _origin!,
        destination: _destination!,
        departure: _departure!,
        startTime: _startTime!,
        amount: int.parse(_amountController.text),
        originLat: _originLat.toString(),
        originLgt: _originLng.toString(),
        destinationLat: _destinationLat.toString(),
        destinationLgt: _destinationLng.toString(),
      );

      if (trip != null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Trip created successfully!"),
            backgroundColor: Colors.green,
          ),
        );
        context.go('/trips');
      }
    } catch (e) {
      if (mounted) {
        final errorMessage = e
                .toString()
                .contains('similar trip already exists')
            ? "You already have a trip scheduled for this route at the same time"
            : "Error creating trip: $e";

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMessage),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 4),
            action: e.toString().contains('similar trip already exists')
                ? SnackBarAction(
                    label: 'View Trips',
                    textColor: Colors.white,
                    onPressed: () {
                      context.go('/trips');
                    },
                  )
                : null,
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
    return Scaffold(
      appBar: AppBar(
        title: const Text("Add Trip"),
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
                      Icons.add_road,
                      size: 48,
                      color: AppTheme.primaryOrange,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      "Create New Trip",
                      style:
                          Theme.of(context).textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      "Enter trip details to create a new journey",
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
                    // Vehicle Section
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
                            if (_isLoadingVehicles)
                              const Center(
                                child: Padding(
                                  padding: EdgeInsets.all(16.0),
                                  child: CircularProgressIndicator(),
                                ),
                              )
                            else if (_vehicles.isEmpty)
                              Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: Colors.grey[100],
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Column(
                                  children: [
                                    const Text(
                                      "No vehicles found",
                                      style: TextStyle(
                                        fontSize: 16,
                                        color: Colors.grey,
                                      ),
                                    ),
                                    const SizedBox(height: 16),
                                    ElevatedButton.icon(
                                      onPressed: () async {
                                        final Object? result =
                                            await context.push('/vehicles/add');
                                        if (result is DriverVehicle) {
                                          setState(() {
                                            _vehicles = [result];
                                            _selectedVehicle = result;
                                          });
                                        }
                                      },
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: AppTheme.primaryOrange,
                                        padding: const EdgeInsets.symmetric(
                                            vertical: 12, horizontal: 16),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(8),
                                        ),
                                      ),
                                      icon: const Icon(Icons.add),
                                      label: const Text("Add Vehicle"),
                                    ),
                                  ],
                                ),
                              )
                            else
                              DropdownButtonFormField<DriverVehicle>(
                                initialValue: _selectedVehicle,
                                decoration: InputDecoration(
                                  labelText: "Select Vehicle",
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  filled: true,
                                  fillColor: Colors.grey[50],
                                  prefixIcon: const Icon(Icons.time_to_leave),
                                ),
                                items: _vehicles.map((vehicle) {
                                  return DropdownMenuItem(
                                    value: vehicle,
                                    child: Text(
                                      "${vehicle.vehicleName} (${vehicle.vehicleRegNo})",
                                    ),
                                  );
                                }).toList(),
                                onChanged: (value) {
                                  setState(() {
                                    _selectedVehicle = value;
                                  });
                                },
                                validator: (value) {
                                  if (value == null) {
                                    return "Please select a vehicle";
                                  }
                                  return null;
                                },
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Location Section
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
                                Icon(Icons.location_on,
                                    color: AppTheme.primaryOrange),
                                SizedBox(width: 8),
                                Text(
                                  "Trip Location",
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            LocationPicker(
                              hint: "Enter origin location",
                              focusNode: _originFocusNode,
                              onLocationSelected: (address, lat, lng) {
                                setState(() {
                                  _origin = address;
                                  _originLat = lat;
                                  _originLng = lng;
                                });
                              },
                            ),
                            const SizedBox(height: 16),
                            LocationPicker(
                              hint: "Enter destination location",
                              focusNode: _destinationFocusNode,
                              onLocationSelected: (address, lat, lng) {
                                setState(() {
                                  _destination = address;
                                  _destinationLat = lat;
                                  _destinationLng = lng;
                                });
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Details Section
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
                                Icon(Icons.payments_outlined,
                                    color: AppTheme.primaryOrange),
                                SizedBox(width: 8),
                                Text(
                                  "Trip Details",
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _amountController,
                              decoration: InputDecoration(
                                labelText: "Amount (UGX)",
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                filled: true,
                                fillColor: Colors.grey[50],
                                prefixIcon: const Icon(Icons.money),
                              ),
                              keyboardType: TextInputType.number,
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return "Please enter trip amount";
                                }
                                if (int.tryParse(value) == null) {
                                  return "Please enter a valid amount";
                                }
                                return null;
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Schedule Section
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
                                Icon(Icons.calendar_today,
                                    color: AppTheme.primaryOrange),
                                SizedBox(width: 8),
                                Text(
                                  "Trip Schedule",
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            Material(
                              color: Colors.grey[50],
                              borderRadius: BorderRadius.circular(10),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(10),
                                onTap: () async {
                                  final date = await showDatePicker(
                                    context: context,
                                    initialDate: DateTime.now(),
                                    firstDate: DateTime.now(),
                                    lastDate: DateTime.now()
                                        .add(const Duration(days: 30)),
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
                                  if (date != null) {
                                    setState(() {
                                      _departure = date;
                                    });
                                  }
                                },
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 16),
                                  child: Row(
                                    children: [
                                      const Icon(Icons.calendar_month),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            const Text(
                                              "Departure Date",
                                              style: TextStyle(
                                                fontSize: 16,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              _departure != null
                                                  ? DateFormat(
                                                          'EEEE, MMM dd, yyyy')
                                                      .format(_departure!)
                                                  : "Select a date",
                                              style: TextStyle(
                                                color: _departure != null
                                                    ? Colors.black
                                                    : Colors.grey,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const Icon(Icons.arrow_drop_down),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                            Material(
                              color: Colors.grey[50],
                              borderRadius: BorderRadius.circular(10),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(10),
                                onTap: () async {
                                  final time = await showTimePicker(
                                    context: context,
                                    initialTime: TimeOfDay.now(),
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
                                  if (time != null && _departure != null) {
                                    setState(() {
                                      _startTime = DateTime(
                                        _departure!.year,
                                        _departure!.month,
                                        _departure!.day,
                                        time.hour,
                                        time.minute,
                                      );
                                    });
                                  } else if (time != null) {
                                    // If departure date is not set, use current date with selected time
                                    final now = DateTime.now();
                                    setState(() {
                                      _startTime = DateTime(
                                        now.year,
                                        now.month,
                                        now.day,
                                        time.hour,
                                        time.minute,
                                      );
                                    });
                                  }
                                },
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 16),
                                  child: Row(
                                    children: [
                                      const Icon(Icons.access_time),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            const Text(
                                              "Start Time",
                                              style: TextStyle(
                                                fontSize: 16,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              _startTime != null
                                                  ? DateFormat('hh:mm a')
                                                      .format(_startTime!)
                                                  : "Select a time",
                                              style: TextStyle(
                                                color: _startTime != null
                                                    ? Colors.black
                                                    : Colors.grey,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const Icon(Icons.arrow_drop_down),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 28),

                    // Create Button
                    ElevatedButton(
                      onPressed: _isLoading ? null : _createTrip,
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
                              "CREATE TRIP",
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                    ),
                    const SizedBox(height: 20),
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
