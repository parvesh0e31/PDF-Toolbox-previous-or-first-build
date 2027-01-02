import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

class PdfAiService {
  Future<String> chat({
    required Uri endpoint,
    required String apiKey,
    required String model,
    required String documentText,
    required String question,
  }) async {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      if (apiKey.isNotEmpty) 'Authorization': 'Bearer $apiKey',
    };
    final response = await http.post(
      endpoint,
      headers: headers,
      body: jsonEncode({
        'model': model,
        'messages': [
          {
            'role': 'system',
            'content':
                'Answer only using the supplied PDF text. Cite page numbers when possible. '
                'If the information is not present, say it is not present.',
          },
          {
            'role': 'user',
            'content': 'PDF CONTENT:\n$documentText\n\nQUESTION:\n$question',
          },
        ],
        'temperature': 0.2,
      }),
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw HttpException(
        'AI endpoint returned ${response.statusCode}: ${response.body}',
        uri: endpoint,
      );
    }
    final decoded = jsonDecode(response.body);
    final choices = decoded is Map ? decoded['choices'] as List? : null;
    if (choices == null || choices.isEmpty) {
      throw const FormatException(
        'The AI endpoint returned no chat completion.',
      );
    }
    final message = choices.first is Map ? choices.first['message'] : null;
    final content = message is Map ? message['content'] : null;
    if (content is String && content.trim().isNotEmpty) {
      return content.trim();
    }
    throw const FormatException(
      'The AI endpoint did not return a text response.',
    );
  }
}
