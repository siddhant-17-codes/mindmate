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

/*import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:get/get.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/chat_message_model.dart';
import '../services/api/chatbot_api_service.dart';

class ChatController extends GetxController {
  RxList<ChatMessage> messages = <ChatMessage>[].obs;

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final String userId = FirebaseAuth.instance.currentUser?.uid ?? '';

  String currentSessionId = "";

  final ApiService _apiService = ApiService();

  FirebaseFirestore get firestore => _firestore;

  Future<void> loadMessagesFromSession(String sessionId) async {
    messages.clear();
    currentSessionId = sessionId;

    final snapshot =
        await _firestore
            .collection('chats')
            .doc(userId)
            .collection('sessions')
            .doc(sessionId)
            .collection('messages')
            .orderBy('timestamp')
            .get();

    messages.value =
        snapshot.docs.map((doc) => ChatMessage.fromMap(doc.data())).toList();
  }

  Future<void> sendMessage(String content, String sender) async {
    if (currentSessionId.isEmpty) {
      currentSessionId = DateTime.now().toIso8601String();
      await _firestore
          .collection('chats')
          .doc(userId)
          .collection('sessions')
          .doc(currentSessionId)
          .set({'createdAt': Timestamp.now()});
    }

    final message = ChatMessage(
      sender: sender,
      message: content,
      timestamp: DateTime.now(),
    );

    messages.add(message);

    await _firestore
        .collection('chats')
        .doc(userId)
        .collection('sessions')
        .doc(currentSessionId)
        .collection('messages')
        .add(message.toMap());

    if (sender == 'user') {
      // Call API only when user sends message
      final response = await _apiService.getBotResponse(content);
      await sendMessage(response, 'bot'); // Save bot reply recursively
    }
  }
}*/
