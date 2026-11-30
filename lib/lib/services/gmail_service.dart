
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

class GmailService {
  static const String baseUrl = 'http://127.0.0.1:8000';

  // Open Google sign-in to connect Gmail.
  static Future<void> connectGmail() async {
    final uri = Uri.parse('$baseUrl/api/auth/google');

    final opened = await launchUrl(
      uri,
      mode: LaunchMode.externalApplication,
    );

    if (!opened) {
      throw Exception('Could not open Google sign-in page.');
    }
  }

  // Check Gmail connection status.
  static Future<bool> checkConnection(String email) async {
    final uri = Uri.parse(
      '$baseUrl/api/auth/gmail/status',
    ).replace(
      queryParameters: {'email': email},
    );

    final response = await http
        .get(uri)
        .timeout(const Duration(seconds: 20));

    if (response.statusCode != 200) {
      throw Exception(
        'Connection check failed: ${response.statusCode}',
      );
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;

    return data['connected'] == true;
  }
}
