import 'package:flutter/material.dart';
import 'package:gomate/models/models.dart';
import 'package:gomate/repositories/trip_repository.dart';

class TripSearchPicker extends StatefulWidget {
  final Function(String address) onTripSelected;
  final String hint;
  final bool isOrigin;

  const TripSearchPicker({
    super.key,
    required this.onTripSelected,
    required this.hint,
    required this.isOrigin,
  });

  @override
  State<TripSearchPicker> createState() => _TripSearchPickerState();
}

class _TripSearchPickerState extends State<TripSearchPicker> {
  final TextEditingController _controller = TextEditingController();
  final TripRepository _tripRepository = TripRepository();
  List<Trip> _suggestions = [];
  String? _lastSelectedValue;

  void _fetchSuggestions(String input) async {
    if (input.isEmpty) {
      setState(() {
        _suggestions = [];
      });
      return;
    }

    final trips = await _tripRepository.findAvailableTrips(
      originOrDestination: input,
    );
    setState(() {
      if (mounted) {
        _suggestions = trips.where((trip) {
          return trip.origin != _lastSelectedValue;
        }).toList();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _controller,
          decoration: InputDecoration(
            hintText: widget.hint,
            border: const OutlineInputBorder(),
          ),
          onChanged: _fetchSuggestions,
        ),
        if (_suggestions.isNotEmpty)
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: Colors.grey),
              borderRadius: BorderRadius.circular(4),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            constraints: const BoxConstraints(maxHeight: 200),
            margin: const EdgeInsets.only(top: 4),
            child: Material(
              elevation: 0,
              child: ListView.builder(
                shrinkWrap: true,
                physics: const ClampingScrollPhysics(),
                itemCount: _suggestions.length,
                itemBuilder: (context, index) {
                  final trip = _suggestions[index];
                  return ListTile(
                    dense: true,
                    title:
                        Text(widget.isOrigin ? trip.origin : trip.destination),
                    onTap: () {
                      _controller.text =
                          widget.isOrigin ? trip.origin : trip.destination;
                      _lastSelectedValue = _controller.text;
                      widget.onTripSelected(_lastSelectedValue!);
                      setState(() {
                        _suggestions = [];
                      });
                    },
                  );
                },
              ),
            ),
          ),
      ],
    );
  }
}
