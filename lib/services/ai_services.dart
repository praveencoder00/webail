
import 'dart:convert';

import 'package:http/http.dart' as http;

class AIService {
  // FastAPI backend running on your Windows laptop.
  static const String baseUrl = 'http://127.0.0.1:8000';

  static Future<String> sendMessage(String prompt) async {
    final uri = Uri.parse('$baseUrl/api/ai/chat');

    final response = await http
        .post(
          uri,
          headers: {
            'Content-Type': 'application/json',
          },
          body: jsonEncode({
            'prompt': prompt,
          }),
        )
        .timeout(const Duration(seconds: 60));

    if (response.statusCode != 200) {
      throw Exception(
        'AI server returned ${response.statusCode}: ${response.body}',
      );
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;

    final answer = data['response']?.toString().trim();

    if (answer == null || answer.isEmpty) {
      throw Exception('MailMind returned an empty response.');
    }

    return answer;
  }
}
