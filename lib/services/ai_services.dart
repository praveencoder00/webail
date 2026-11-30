
import 'dart:convert';

import 'package:http/http.dart' as http;

class AIService {
  static const String baseUrl = 'http://127.0.0.1:8000';

  // Preserve conversation context between requests.
  static String? _conversationId;

  static Future<String> sendMessage(String prompt) async {
    final uri = Uri.parse('$baseUrl/api/assistant/chat');

    final response = await http
        .post(
          uri,
          headers: {
            'Content-Type': 'application/json',
          },
          body: jsonEncode({
            'message': prompt,
            'conversation_id': _conversationId,
          }),
        )
        .timeout(const Duration(seconds: 90));

    if (response.statusCode != 200) {
      throw Exception(
        'MailMind server returned ${response.statusCode}: ${response.body}',
      );
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;

    // Save the conversation ID for the next request.
    _conversationId = data['conversation_id']?.toString();

    final answer = data['response']?.toString().trim();

    if (answer == null || answer.isEmpty) {
      throw Exception('MailMind returned an empty response.');
    }

    return answer;
  }
}
