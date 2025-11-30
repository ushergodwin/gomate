import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'dart:convert'; // Import for JSON decoding

class Sms {
  final String recipients;
  final String message;

  Sms({required this.recipients, required this.message});

  Future<bool> send() async {
    const String smsUrl = 'https://cinemaug.com/sms/'; // Updated SMS URL
    final String fullUrl = '$smsUrl?number=$recipients&message=$message';

    try {
      // Make direct request for both web and mobile platforms
      final response = await http.get(Uri.parse(fullUrl));

      // Log the response for debugging
      debugPrint('Response from SMS API: ${response.body}');

      // Check if the response is successful
      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);
        // Check for the success message in the response
        return responseData['status'] == 200; // Return true if status is 200
      } else {
        debugPrint('Error: ${response.statusCode} - ${response.reasonPhrase}');
        return false; // Return false for non-200 responses
      }
    } catch (e) {
      debugPrint('Error sending sms: $e');
      return false; // Return false on error
    }
  }
}
