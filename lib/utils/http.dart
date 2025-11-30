import 'package:http/http.dart' as http;

class Http {
  static Future<http.Response> get(String url,
      {Map<String, dynamic>? queryParams, Map<String, String>? headers}) async {
    try {
      if (queryParams != null) {
        final uri = Uri.parse(url).replace(queryParameters: queryParams);
        final response = await http.get(uri, headers: headers);
        return response;
      } else {
        final response = await http.get(Uri.parse(url), headers: headers);
        return response;
      }
    } catch (e) {
      throw Exception('Failed to send GET request: $e');
    }
  }

  static Future<http.Response> post(String url, Map<String, dynamic> body,
      {Map<String, String>? headers}) async {
    try {
      final response =
          await http.post(Uri.parse(url), body: body, headers: headers);
      return response;
    } catch (e) {
      throw Exception('Failed to send POST request: $e');
    }
  }
}
