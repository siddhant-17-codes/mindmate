import 'package:get/get.dart';
import '../services/api/chatbot_api_service.dart';

class ChatController extends GetxController {
  final chat = <Map<String, String>>[].obs;
  final ApiService _api = ApiService();

  Future<void> sendMessage(String message) async {
    chat.add({'role': 'user', 'content': message});
    final response = await _api.getBotResponse(message);
    chat.add({'role': 'bot', 'content': response});
  }
}
