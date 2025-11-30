import "package:flutter/material.dart";
import "package:gomate/config/supabase_client.dart";
import "package:gomate/models/models.dart";
import "package:gomate/utils/pdf_export.dart";
import "package:intl/intl.dart";

class PairRequestsSection extends StatefulWidget {
  const PairRequestsSection({super.key});

  @override
  State<PairRequestsSection> createState() => _PairRequestsSectionState();
}

class _PairRequestsSectionState extends State<PairRequestsSection> {
  bool _isLoading = true;
  bool _isDeletingRequest = false;
  int? _deletingRequestId;
  List<TripPair> _pairRequests = [];
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadPairRequests();
  }

  Future<void> _loadPairRequests() async {
    try {
      setState(() {
        _isLoading = true;
        _error = null;
      });

      final response = await supabase.from("trip_pair").select("""
            *,
            driver:driver_id(
              id,
              license_number,
              user_id,
              user:user_id(
                id,
                first_name,
                last_name,
                phone_number
              ),
              rating
            ),
            passenger:passenger_id(
              *,
              user:user_id(*)
            ),
            trip:trip_id(*)
          """).order("action_at", ascending: false);

      if (!mounted) return;

      setState(() {
        _pairRequests =
            (response as List).map((pair) => TripPair.fromJson(pair)).toList();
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

  Future<void> _deletePairRequest(int requestId) async {
    try {
      setState(() {
        _isDeletingRequest = true;
        _deletingRequestId = requestId;
      });

      await supabase.from("trip_pair").delete().eq("id", requestId);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Pair request deleted successfully")),
      );

      _loadPairRequests();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Error deleting pair request: ${error.toString()}"),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isDeletingRequest = false;
          _deletingRequestId = null;
        });
      }
    }
  }

  Future<void> _exportToPdf() async {
    final dateFormat = DateFormat('MMM dd, yyyy HH:mm');
    final headers = [
      "Driver",
      "Passenger",
      "Status",
      "Payment Method",
      "Action At"
    ];
    final data = _pairRequests.map((request) {
      return [
        "${request.driver?.firstName ?? 'N/A'} ${request.driver?.lastName ?? ''}",
        "${request.passenger?.user?.firstName ?? 'N/A'} ${request.passenger?.user?.lastName ?? ''}",
        request.pairStatus.toUpperCase(),
        request.paymentMethod,
        dateFormat.format(request.actionAt.toLocal()),
      ];
    }).toList();

    await PdfExportUtil.exportToPdf(
      title: "GoMate Pair Requests Report",
      headers: headers,
      data: data,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Pair Requests"),
        actions: [
          IconButton(
            icon: const Icon(Icons.print),
            onPressed: _exportToPdf,
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadPairRequests,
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
                        onPressed: _loadPairRequests,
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
                        "All Pair Requests",
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 24),
                      PaginatedDataTable(
                        columns: const [
                          DataColumn(label: Text("Driver")),
                          DataColumn(label: Text("Passenger")),
                          DataColumn(label: Text("Status")),
                          DataColumn(label: Text("Payment Method")),
                          DataColumn(label: Text("Action At")),
                          DataColumn(label: Text("Actions")),
                        ],
                        source: _PairRequestsDataSource(
                          pairRequests: _pairRequests,
                          isDeletingRequest: _isDeletingRequest,
                          deletingRequestId: _deletingRequestId,
                          onDelete: (requestId) async {
                            final confirmed = await showDialog<bool>(
                              context: context,
                              builder: (context) => AlertDialog(
                                title: const Text("Delete Pair Request"),
                                content: const Text(
                                  "Are you sure you want to delete this pair request? This action cannot be undone.",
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
                              await _deletePairRequest(requestId);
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

class _PairRequestsDataSource extends DataTableSource {
  final List<TripPair> pairRequests;
  final bool isDeletingRequest;
  final int? deletingRequestId;
  final Function(int) onDelete;

  _PairRequestsDataSource({
    required this.pairRequests,
    required this.isDeletingRequest,
    required this.deletingRequestId,
    required this.onDelete,
  });

  @override
  DataRow? getRow(int index) {
    if (index >= pairRequests.length) return null;
    final request = pairRequests[index];
    final isDeleting = isDeletingRequest && deletingRequestId == request.id;

    return DataRow(
      cells: [
        DataCell(Text(
            "${request.driver?.firstName ?? 'N/A'} ${request.driver?.lastName ?? ''}")),
        DataCell(Text(
            "${request.passenger?.user?.firstName ?? 'N/A'} ${request.passenger?.user?.lastName ?? ''}")),
        DataCell(Text(request.pairStatus.toUpperCase())),
        DataCell(Text(request.paymentMethod)),
        DataCell(Text(request.actionAt.toLocal().toString())),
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
                  onPressed: () => onDelete(request.id),
                ),
        ),
      ],
    );
  }

  @override
  bool get isRowCountApproximate => false;

  @override
  int get rowCount => pairRequests.length;

  @override
  int get selectedRowCount => 0;
}
