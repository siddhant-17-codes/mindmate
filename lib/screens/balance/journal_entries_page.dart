import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:mindmate/controllers/journal_controller.dart';
import 'package:mindmate/models/journal_entry_model.dart';

class JournalEntriesPage extends StatefulWidget {
  const JournalEntriesPage({super.key});

  @override
  State<JournalEntriesPage> createState() => _JournalEntriesPageState();
}

class _JournalEntriesPageState extends State<JournalEntriesPage> {
  final _controller = JournalController();
  JournalEntry? _lastDeletedEntry;
  int? _lastDeletedIndex;

  void _deleteEntry(int index) {
    setState(() {
      _lastDeletedEntry = _controller.getEntries()[index];
      _lastDeletedIndex = index;
      _controller.deleteEntry(index);
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Entry deleted'),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () {
            if (_lastDeletedEntry != null && _lastDeletedIndex != null) {
              setState(() {
                _controller.addEntryAt(_lastDeletedEntry!, _lastDeletedIndex!);
              });
            }
          },
        ),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final entries = _controller.getEntries();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Journal Entries'),
        backgroundColor: Colors.teal,
      ),
      body:
          entries.isEmpty
              ? const Center(child: Text('No entries yet.'))
              : ListView.builder(
                itemCount: entries.length,
                itemBuilder: (_, index) {
                  final entry = entries[index];
                  final formattedDate = DateFormat(
                    'dd MMM yyyy – hh:mm a',
                  ).format(entry.timestamp);
                  return Card(
                    margin: const EdgeInsets.symmetric(
                      vertical: 8,
                      horizontal: 12,
                    ),
                    child: ListTile(
                      title: Text(entry.text),
                      subtitle: Text(formattedDate),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () => _deleteEntry(index),
                      ),
                    ),
                  );
                },
              ),
    );
  }
}
