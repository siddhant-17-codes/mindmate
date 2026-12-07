/*import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ChatHistoryService {
  final user = FirebaseAuth.instance.currentUser;

  CollectionReference get _chatCollection => FirebaseFirestore.instance
      .collection('chat_history')
      .doc(user!.uid)
      .collection('chats');

  Future<void> saveMessage(String message, String sender) async {
    await _chatCollection.add({
      'message': message,
      'sender': sender,
      'timestamp': FieldValue.serverTimestamp(),
    });
  }

  Stream<List<Map<String, dynamic>>> getChatHistory() {
    return _chatCollection
        .orderBy('timestamp')
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs
                  .map((doc) => doc.data() as Map<String, dynamic>)
                  .toList(),
        );
  }
}*/
