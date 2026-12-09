import 'package:flutter/material.dart';
import 'package:mindmate/services/firebase/journal_service.dart';
import 'package:mindmate/widgets/help_card.dart';
import 'package:mindmate_core/mindmate_core.dart';
import 'journal_entries_page.dart';

class JournalingPage extends StatefulWidget {
  const JournalingPage({super.key});

  @override
  State<JournalingPage> createState() => _JournalingPageState();
}

class _JournalingPageState extends State<JournalingPage> {
  final TextEditingController _controller = TextEditingController();
  final JournalBook? _book = journalForCurrentUser();
  bool _saving = false;
  bool _showHelp = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _say(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _saveJournal() async {
    final book = _book;
    if (book == null || _saving) return;
    setState(() => _saving = true);
    final result = await book.save(_controller.text);
    if (!mounted) return;
    setState(() {
      _saving = false;
      if (result.risk == RiskLevel.crisis) _showHelp = true;
    });
    switch (result.status) {
      case JournalSaveStatus.saved:
        _controller.clear();
        _say('Journal entry saved');
      case JournalSaveStatus.empty:
        break;
      case JournalSaveStatus.tooLong:
        _say('Too long: keep an entry under $journalMaxChars characters.');
      case JournalSaveStatus.failed:
        _say('Could not save. Your text is still here; try again.');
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
            if (_showHelp) ...[
              const SizedBox(height: 10),
              const HelpCard(),
            ],
            const SizedBox(height: 10),
            ElevatedButton.icon(
              onPressed: _saving ? null : _saveJournal,
              icon: const Icon(Icons.save),
              label: Text(_saving ? 'Saving…' : 'Save Journal'),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.black),
            ),
          ],
        ),
      ),
    );
  }
}
