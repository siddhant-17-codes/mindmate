import 'package:get/get.dart';
import 'package:mindmate/services/api/chatbot_api_service.dart';

class ChatController extends GetxController {
  var chat = <Map<String, String>>[].obs;
  final ApiService apiService = ApiService();

  Future<void> sendMessage(String message) async {
    chat.add({'role': 'user', 'content': message});

    String botReply = await apiService.getBotResponse(message);

    chat.add({'role': 'bot', 'content': botReply});
  }
}
//This is ChatController
