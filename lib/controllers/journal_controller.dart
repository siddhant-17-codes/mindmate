/* import '../models/journal_entry_model.dart';

class JournalController {
  static final JournalController _instance = JournalController._internal();

  factory JournalController() {
    return _instance;
  }

  JournalController._internal();

  final List<JournalEntry> _entries = [];

  void addEntry(String text) {
    final entry = JournalEntry(text: text, timestamp: DateTime.now());
    _entries.insert(0, entry); // Insert at the top
  }

  List<JournalEntry> getEntries() {
    return _entries;
  }
}
 */

import '../models/journal_entry_model.dart';

class JournalController {
  static final JournalController _instance = JournalController._internal();

  factory JournalController() {
    return _instance;
  }

  JournalController._internal();

  final List<JournalEntry> _entries = [];

  void addEntry(String text) {
    final entry = JournalEntry(text: text, timestamp: DateTime.now());
    _entries.insert(0, entry);
  }

  void deleteEntry(int index) {
    _entries.removeAt(index);
  }

  void addEntryAt(JournalEntry entry, int index) {
    _entries.insert(index, entry);
  }

  List<JournalEntry> getEntries() {
    return _entries;
  }
}
