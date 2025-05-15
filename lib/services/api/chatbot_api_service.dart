import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiService {
  static const String apiUrl = 'https://mindmate-bot.glitch.me/chat';

  Future<String> getBotResponse(String userMessage) async {
    final response = await http.post(
      Uri.parse(apiUrl),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'message': userMessage}),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data['reply'] ?? 'No response.';
    } else {
      return 'Error ${response.statusCode}: Unable to fetch response.';
    }
  }
}

//This provide api service
