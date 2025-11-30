import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:google_places_flutter/google_places_flutter.dart';

class LocationPicker extends StatefulWidget {
  final Function(String address, double lat, double lng) onLocationSelected;
  final String hint;
  final FocusNode? focusNode;
  final String? initialValue;

  const LocationPicker({
    super.key,
    required this.onLocationSelected,
    required this.hint,
    this.focusNode,
    this.initialValue,
  });

  @override
  State<LocationPicker> createState() => _LocationPickerState();
}

class _LocationPickerState extends State<LocationPicker> {
  late final TextEditingController _controller;
  List<dynamic> _suggestions = [];
  bool _isLoading = false;
  Timer? _debounce;

  bool get _useWebVersion => kIsWeb;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialValue);
  }

  @override
  void dispose() {
    _controller.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  Future<void> _fetchSuggestions(String input) async {
    if (input.isEmpty) {
      setState(() => _suggestions = []);
      return;
    }

    setState(() => _isLoading = true);

    try {
      final url = Uri.parse(
        'https://cinemaug.com/maps/google_places_proxy.php?input=${Uri.encodeComponent(input)}&country=ug',
      );

      final response = await http.get(url);
      if (response.statusCode == 200) {
        final results = json.decode(response.body);
        setState(() => _suggestions = results);
      } else {
        setState(() => _suggestions = []);
      }
    } catch (_) {
      setState(() => _suggestions = []);
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _onWebInputChanged(String value) {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () {
      _fetchSuggestions(value);
    });
  }

  void _onSuggestionTap(Map<String, dynamic> item) {
    _controller.text = item['description'];
    widget.onLocationSelected(item['description'], item['lat'], item['lng']);
    setState(() => _suggestions = []);
  }

  Widget _buildWebPicker() {
    return Column(
      children: [
        TextField(
          controller: _controller,
          focusNode: widget.focusNode,
          decoration: InputDecoration(
            hintText: widget.hint,
            border: const OutlineInputBorder(),
            suffixIcon: _isLoading
                ? const Padding(
                    padding: EdgeInsets.all(10),
                    child: SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                : const Icon(Icons.search),
          ),
          onChanged: _onWebInputChanged,
        ),
        if (_suggestions.isNotEmpty)
          Container(
            constraints: const BoxConstraints(maxHeight: 300),
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: _suggestions.length,
              itemBuilder: (context, index) {
                final item = _suggestions[index];
                return ListTile(
                  title: Text(item['description']),
                  onTap: () => _onSuggestionTap(item),
                );
              },
            ),
          ),
      ],
    );
  }

  Widget _buildMobilePicker() {
    return GooglePlaceAutoCompleteTextField(
      textEditingController: _controller,
      googleAPIKey: "AIzaSyBQKw2vj3Wjow-0p69Wz8okjJ470gVOhNo",
      inputDecoration: InputDecoration(
        hintText: widget.hint,
        border: const OutlineInputBorder(),
      ),
      countries: const ["ug"],
      isLatLngRequired: true,
      getPlaceDetailWithLatLng: (prediction) {
        final lat = double.parse(prediction.lat!);
        final lng = double.parse(prediction.lng!);
        widget.onLocationSelected(prediction.description!, lat, lng);
      },
      itemClick: (prediction) {
        _controller.text = prediction.description!;
      },
      focusNode: widget.focusNode,
    );
  }

  @override
  Widget build(BuildContext context) {
    return _useWebVersion ? _buildWebPicker() : _buildMobilePicker();
  }
}
