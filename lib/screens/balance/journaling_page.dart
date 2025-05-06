import 'package:flutter/material.dart';
import 'package:mindmate/controllers/journal_controller.dart';
import 'journal_entries_page.dart';

class JournalingPage extends StatefulWidget {
  const JournalingPage({super.key});

  @override
  State<JournalingPage> createState() => _JournalingPageState();
}

class _JournalingPageState extends State<JournalingPage> {
  final TextEditingController _controller = TextEditingController();

  void _saveJournal() {
    if (_controller.text.trim().isNotEmpty) {
      JournalController().addEntry(_controller.text.trim());
      _controller.clear();

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Journal entry added')));
    }
  }

  void _viewEntries() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const JournalEntriesPage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Write Journal'),
        backgroundColor: Colors.teal,
        actions: [
          IconButton(
            icon: const Icon(Icons.library_books),
            onPressed: _viewEntries,
            tooltip: 'View Entries',
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            const Text(
              "Keep record of your thoughts or feelings.",
              style: TextStyle(fontSize: 18),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: TextField(
                controller: _controller,
                maxLines: null,
                expands: true,
                decoration: const InputDecoration(
                  hintText: "Write your thoughts or feelings here...",
                  border: OutlineInputBorder(),
                ),
              ),
            ),
            const SizedBox(height: 10),
            ElevatedButton.icon(
              onPressed: _saveJournal,
              icon: const Icon(Icons.save),
              label: const Text("Save Journal"),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.black),
            ),
          ],
        ),
      ),
    );
  }
}
