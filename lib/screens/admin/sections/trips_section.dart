import "package:flutter/material.dart";
import "package:gomate/config/supabase_client.dart";
import "package:gomate/models/models.dart";
import "package:gomate/utils/pdf_export.dart";
import "package:intl/intl.dart";

class TripsSection extends StatefulWidget {
  const TripsSection({super.key});

  @override
  State<TripsSection> createState() => _TripsSectionState();
}

class _TripsSectionState extends State<TripsSection> {
  bool _isLoading = true;
  bool _isDeletingTrip = false;
  int? _deletingTripId;
  List<Trip> _trips = [];
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadTrips();
  }

  Future<void> _loadTrips() async {
    try {
      setState(() {
        _isLoading = true;
        _error = null;
      });

      final response = await supabase.from("trip").select("""
            *,
            driver:driver_id(*,
              user:user_id(*)
            ),
            vehicle:vehicle_id(*)
          """).order("created_at");

      if (!mounted) return;

      setState(() {
        _trips = (response as List).map((trip) => Trip.fromJson(trip)).toList();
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

  Future<void> _deleteTrip(int tripId) async {
    try {
      setState(() {
        _isDeletingTrip = true;
        _deletingTripId = tripId;
      });

      await supabase.from("trip").delete().eq("id", tripId);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Trip deleted successfully")),
      );

      _loadTrips();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Error deleting trip: ${error.toString()}"),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isDeletingTrip = false;
          _deletingTripId = null;
        });
      }
    }
  }

  Future<void> _exportToPdf() async {
    final dateFormat = DateFormat('MMM dd, yyyy HH:mm');
    final headers = [
      "Origin",
      "Destination",
      "Driver",
      "Vehicle",
      "Amount",
      "Departure"
    ];
    final data = _trips.map((trip) {
      return [
        trip.origin,
        trip.destination,
        trip.driver != null
            ? "${trip.driver!.user!.firstName} ${trip.driver!.user!.lastName}"
            : "N/A",
        trip.vehicle?.vehicleName ?? "N/A",
        "UGX ${trip.amount}",
        dateFormat.format(trip.departure.toLocal()),
      ];
    }).toList();

    await PdfExportUtil.exportToPdf(
      title: "GoMate Trips Report",
      headers: headers,
      data: data,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Trips"),
        actions: [
          IconButton(
            icon: const Icon(Icons.print),
            onPressed: _exportToPdf,
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadTrips,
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
                        onPressed: _loadTrips,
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
                        "All Trips",
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 24),
                      PaginatedDataTable(
                        columns: const [
                          DataColumn(label: Text("Origin")),
                          DataColumn(label: Text("Destination")),
                          DataColumn(label: Text("Driver")),
                          DataColumn(label: Text("Vehicle")),
                          DataColumn(label: Text("Amount")),
                          DataColumn(label: Text("Departure")),
                          DataColumn(label: Text("Actions")),
                        ],
                        source: _TripsDataSource(
                          trips: _trips,
                          isDeletingTrip: _isDeletingTrip,
                          deletingTripId: _deletingTripId,
                          onDelete: (tripId) async {
                            final confirmed = await showDialog<bool>(
                              context: context,
                              builder: (context) => AlertDialog(
                                title: const Text("Delete Trip"),
                                content: const Text(
                                  "Are you sure you want to delete this trip? This action cannot be undone.",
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
                              await _deleteTrip(tripId);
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

class _TripsDataSource extends DataTableSource {
  final List<Trip> trips;
  final bool isDeletingTrip;
  final int? deletingTripId;
  final Function(int) onDelete;

  _TripsDataSource({
    required this.trips,
    required this.isDeletingTrip,
    required this.deletingTripId,
    required this.onDelete,
  });

  @override
  DataRow? getRow(int index) {
    if (index >= trips.length) return null;
    final trip = trips[index];
    final isDeleting = isDeletingTrip && deletingTripId == trip.id;

    return DataRow(
      cells: [
        DataCell(Text(trip.origin)),
        DataCell(Text(trip.destination)),
        DataCell(Text(trip.driver != null
            ? "${trip.driver!.user!.firstName} ${trip.driver!.user!.lastName}"
            : "N/A")),
        DataCell(Text(trip.vehicle?.vehicleName ?? "N/A")),
        DataCell(Text("UGX ${trip.amount}")),
        DataCell(Text(trip.departure.toLocal().toString())),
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
                  onPressed: () => onDelete(trip.id),
                ),
        ),
      ],
    );
  }

  @override
  bool get isRowCountApproximate => false;

  @override
  int get rowCount => trips.length;

  @override
  int get selectedRowCount => 0;
}
