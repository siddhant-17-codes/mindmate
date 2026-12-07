/*import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../controllers/chat_controller.dart';

class ChatHistoryDrawer extends StatelessWidget {
  final ChatController controller;

  const ChatHistoryDrawer({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: SafeArea(
        child: Column(
          children: [
            const ListTile(
              title: Text(
                'Chat Sessions',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
              ),
            ),
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream:
                    FirebaseFirestore.instance
                        .collection('chats')
                        .doc(controller.userId)
                        .collection('sessions')
                        .orderBy('createdAt', descending: true)
                        .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (snapshot.hasError) {
                    return Center(child: Text("Error: ${snapshot.error}"));
                  }

                  if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                    return const Center(child: Text("No sessions found."));
                  }

                  final docs = snapshot.data!.docs;

                  return ListView.builder(
                    itemCount: docs.length,
                    itemBuilder: (context, index) {
                      final doc = docs[index];
                      final sessionId = doc.id;
                      final createdAt = doc['createdAt'] as Timestamp;

                      return ListTile(
                        title: Text("Session ${index + 1}"),
                        subtitle: Text(
                          createdAt.toDate().toString(),
                          style: const TextStyle(fontSize: 12),
                        ),
                        onTap: () async {
                          final navigator = Navigator.of(
                            context,
                          ); //  Safe before async
                          await controller.loadMessagesFromSession(sessionId);
                          navigator
                              .pop(); // Avoids build context async gap issue
                        },
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}*/
