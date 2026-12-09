import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:mindmate/services/firebase/journal_service.dart';
import 'package:mindmate_core/mindmate_core.dart';

class JournalEntriesPage extends StatefulWidget {
  const JournalEntriesPage({super.key});

  @override
  State<JournalEntriesPage> createState() => _JournalEntriesPageState();
}

class _JournalEntriesPageState extends State<JournalEntriesPage> {
  final JournalBook? _book = journalForCurrentUser();
  bool _loading = true;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final book = _book;
    if (book == null) {
      setState(() {
        _loading = false;
        _failed = true;
      });
      return;
    }
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      await book.open();
    } catch (_) {
      _failed = true;
    }
    if (!mounted) return;
    setState(() => _loading = false);
  }

  Future<void> _deleteEntry(JournalEntry entry) async {
    final book = _book;
    if (book == null) return;
    final messenger = ScaffoldMessenger.of(context);
    final deleted = await book.delete(entry.id);
    if (!mounted) return;
    setState(() {});
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          deleted ? 'Entry deleted' : 'Could not delete. Try again.',
        ),
        action:
            deleted
                ? SnackBarAction(
                  label: 'Undo',
                  onPressed: () async {
                    await book.undoDelete();
                    if (mounted) setState(() {});
                  },
                )
                : null,
        duration: const Duration(seconds: 4),
      ),
    );
  }

  Widget _body() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_failed) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Could not load your entries.'),
            const SizedBox(height: 8),
            TextButton(onPressed: _load, child: const Text('Try again')),
          ],
        ),
      );
    }
    final entries = _book?.entries ?? const <JournalEntry>[];
    if (entries.isEmpty) {
      return const Center(child: Text('No entries yet.'));
    }
    return ListView.builder(
      itemCount: entries.length,
      itemBuilder: (_, index) {
        final entry = entries[index];
        final formattedDate = DateFormat(
          'dd MMM yyyy – hh:mm a',
        ).format(entry.createdAt);
        return Card(
          margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
          child: ListTile(
            title: Text(entry.text),
            subtitle: Text(formattedDate),
            trailing: IconButton(
              icon: const Icon(Icons.delete, color: Colors.red),
              onPressed: () => _deleteEntry(entry),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Journal Entries'),
        backgroundColor: Colors.teal,
      ),
      body: _body(),
    );
  }
}
