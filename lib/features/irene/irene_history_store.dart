import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindmate_core/mindmate_core.dart';
import 'package:path_provider/path_provider.dart';

/// Where Irene's conversations are kept.
///
/// The phone's copy is the one the screen reads, so a chat opens at once and
/// works offline. Each message is also copied to the account, so a new
/// phone gets the conversations back. A failure to copy never stops the
/// conversation.
abstract interface class IreneHistoryStore {
  /// The phone's copy, or the account's copy when the phone has none yet.
  Future<IreneArchive> load();

  /// Writes the phone's copy.
  Future<void> save(IreneArchive archive);

  /// Copies one new message to the account.
  Future<void> mirror(IreneConversation conversation, IreneEntry entry);

  /// Removes conversations from the account.
  Future<void> forget(List<String> conversationIds);

  /// Removes single messages of one conversation from the account.
  Future<void> forgetMessages(String conversationId, List<String> messageIds);
}

/// Kept in memory only: for tests and when nobody is signed in.
class MemoryIreneHistoryStore implements IreneHistoryStore {
  MemoryIreneHistoryStore([IreneArchive? start]) : _json = start?.toJson();

  Map<String, Object?>? _json;
  final mirrored = <String>[];
  final forgotten = <String>[];
  final forgottenMessages = <String>[];

  @override
  Future<IreneArchive> load() async => IreneArchive.fromJson(
    _json == null ? null : jsonDecode(jsonEncode(_json)),
  );

  @override
  Future<void> save(IreneArchive archive) async => _json = archive.toJson();

  @override
  Future<void> mirror(IreneConversation c, IreneEntry e) async =>
      mirrored.add(e.id);

  @override
  Future<void> forget(List<String> ids) async => forgotten.addAll(ids);

  @override
  Future<void> forgetMessages(String conversationId, List<String> ids) async =>
      forgottenMessages.addAll(ids);
}

/// The phone's copy is a file in the app's private folder, named after the
/// account; the account's copy is users/{uid}/chats/{id}/messages/{id}.
class DeviceIreneHistoryStore implements IreneHistoryStore {
  DeviceIreneHistoryStore(this.uid);

  final String uid;

  static String _safe(String uid) =>
      uid.replaceAll(RegExp('[^A-Za-z0-9_-]'), '');
  static String fileName(String uid) => 'irene_${_safe(uid)}.json';

  static Future<File> _file(String uid, [String suffix = '']) async {
    final dir = await getApplicationSupportDirectory();
    return File('${dir.path}/${fileName(uid)}$suffix');
  }

  CollectionReference<Map<String, dynamic>> get _chats => FirebaseFirestore
      .instance
      .collection('users')
      .doc(uid)
      .collection('chats');

  @override
  Future<IreneArchive> load() async {
    try {
      final f = await _file(uid);
      if (await f.exists()) {
        return IreneArchive.fromJson(jsonDecode(await f.readAsString()));
      }
    } catch (e) {
      if (kDebugMode) debugPrint('Irene history unreadable: $e');
    }
    return _fromAccount();
  }

  /// The most recent conversations from the account, for a phone that has
  /// none. The newest one without a page becomes the ongoing one.
  Future<IreneArchive> _fromAccount() async {
    final archive = IreneArchive();
    try {
      final chats = await _chats
          .orderBy('updatedAt', descending: true)
          .limit(30)
          .get()
          .timeout(const Duration(seconds: 12));
      // Every conversation's messages are fetched at the same time.
      final fetched = await Future.wait(
        chats.docs.map(
          (doc) => doc.reference
              .collection('messages')
              .orderBy('createdAt')
              .limit(IreneArchive.maxEntries)
              .get()
              .timeout(const Duration(seconds: 12)),
        ),
      );
      for (var i = 0; i < chats.docs.length; i++) {
        final doc = chats.docs[i];
        final messages = fetched[i];
        final entries = <IreneEntry>[];
        for (final m in messages.docs) {
          final d = m.data();
          final at = d['createdAt'];
          final role = d['role'], text = d['text'];
          if (at is! Timestamp || text is! String) continue;
          if (role != 'user' && role != 'assistant') continue;
          entries.add(
            IreneEntry(
              id: m.id,
              role: role as String,
              text: text,
              at: at.toDate(),
              risk: RiskLevel.values.firstWhere(
                (r) => r.name == d['risk'],
                orElse: () => RiskLevel.none,
              ),
            ),
          );
        }
        if (entries.isEmpty) continue;
        final title = doc.data()['topicTitle'];
        archive.conversations.add(
          IreneConversation(
            id: doc.id,
            startedAt: entries.first.at,
            updatedAt: entries.last.at,
            topicTitle: title is String ? title : null,
            entries: entries,
          ),
        );
      }
      archive.conversations.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      // A page is not copied to the account, so no conversation restored
      // here carries one; the newest is the ongoing one.
      final ongoing = archive.conversations
          .where((c) => c.topicTitle == null)
          .firstOrNull;
      archive.currentId = ongoing?.id;
      if (archive.conversations.isNotEmpty) await save(archive);
    } catch (e) {
      if (kDebugMode) debugPrint('Irene history not restored: $e');
    }
    return archive;
  }

  @override
  Future<void> save(IreneArchive archive) async {
    // Written beside the real file first, so a crash never leaves half of it.
    final temp = await _file(uid, '.tmp');
    await temp.writeAsString(jsonEncode(archive.toJson()), flush: true);
    await temp.rename((await _file(uid)).path);
  }

  @override
  Future<void> mirror(IreneConversation c, IreneEntry e) async {
    try {
      final chat = _chats.doc(c.id);
      await chat.set({
        if (c.entries.length <= 1) 'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        if (c.topicTitle != null && c.topicTitle!.isNotEmpty)
          'topicTitle':
              c.topicTitle!.length > 120
                  ? c.topicTitle!.substring(0, 120)
                  : c.topicTitle,
      }, SetOptions(merge: true));
      await chat.collection('messages').doc(e.id).set({
        'role': e.role,
        'text': e.text.length > 8000 ? e.text.substring(0, 8000) : e.text,
        'risk': e.risk.name,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (err) {
      if (kDebugMode) debugPrint('Irene message not copied: $err');
    }
  }

  @override
  Future<void> forget(List<String> ids) async {
    for (final id in ids) {
      try {
        final chat = _chats.doc(id);
        while (true) {
          final page = await chat.collection('messages').limit(400).get();
          if (page.docs.isEmpty) break;
          final batch = FirebaseFirestore.instance.batch();
          for (final d in page.docs) {
            batch.delete(d.reference);
          }
          await batch.commit();
        }
        await chat.delete();
      } catch (e) {
        if (kDebugMode) debugPrint('Irene conversation not removed: $e');
      }
    }
  }

  @override
  Future<void> forgetMessages(String conversationId, List<String> ids) async {
    try {
      final messages = _chats.doc(conversationId).collection('messages');
      for (var i = 0; i < ids.length; i += 400) {
        final batch = FirebaseFirestore.instance.batch();
        for (final id in ids.skip(i).take(400)) {
          batch.delete(messages.doc(id));
        }
        await batch.commit();
      }
    } catch (e) {
      if (kDebugMode) debugPrint('Irene messages not removed: $e');
    }
  }

  /// Removes the phone's copy for [uid]. Used when the account is deleted.
  static Future<void> eraseLocal(String uid) async {
    try {
      for (final suffix in ['', '.tmp']) {
        final f = await _file(uid, suffix);
        if (await f.exists()) await f.delete();
      }
    } catch (_) {
      // Already gone.
    }
  }
}

/// Every conversation with Irene on this account, shared by every screen.
class IreneHistory extends ChangeNotifier {
  IreneHistory(this.store, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final IreneHistoryStore store;
  final DateTime Function() _clock;
  IreneArchive archive = IreneArchive();
  bool _loaded = false;
  Future<void> _writing = Future.value();

  DateTime now() => _clock();

  Future<IreneHistory> load() async {
    if (_loaded) return this;
    archive = await store.load();
    _loaded = true;
    notifyListeners();
    return this;
  }

  static final _random = Random.secure();
  static const _alphabet = 'abcdefghijklmnopqrstuvwxyz0123456789';

  /// A new id for a conversation or a message.
  static String newId() => List.generate(
    20,
    (_) => _alphabet[_random.nextInt(_alphabet.length)],
  ).join();

  IreneConversation open({String? id, String? topicTitle, String? topicText}) =>
      archive.open(
        id: id,
        topicTitle: topicTitle,
        topicText: topicText,
        now: now(),
        newId: newId,
      );

  /// Keeps [entry] on the phone, then copies it to the account.
  void record(IreneConversation conversation, IreneEntry entry) {
    archive.record(conversation, entry);
    _persist();
    store.mirror(conversation, entry);
    notifyListeners();
  }

  void startFresh() {
    archive.startFresh();
    _persist();
    notifyListeners();
  }

  void remove(String id) {
    archive.remove(id);
    _persist();
    store.forget([id]);
    notifyListeners();
  }

  /// Keeps how a suggested step went (on the phone only).
  void setOutcome(IreneConversation conversation, String id, String outcome) {
    archive.setOutcome(conversation, id, outcome);
    _persist();
    notifyListeners();
  }

  /// Deletes the words of single messages, on the phone and in the account.
  /// A marker stays on screen where each one was.
  void deleteMessages(IreneConversation conversation, Iterable<String> ids) {
    final gone = archive.markDeleted(conversation, ids.toSet());
    if (gone.isEmpty) return;
    _persist();
    store.forgetMessages(conversation.id, gone);
    notifyListeners();
  }

  /// Takes messages out altogether (used when a message is edited).
  void removeMessages(IreneConversation conversation, Iterable<String> ids) {
    final gone = archive.removeEntries(conversation, ids.toSet());
    if (gone.isEmpty) return;
    _persist();
    store.forgetMessages(conversation.id, gone);
    notifyListeners();
  }

  void clear() {
    final ids = [for (final c in archive.conversations) c.id];
    archive.clear();
    _persist();
    store.forget(ids);
    notifyListeners();
  }

  /// Writes one after another, so an older copy never lands last.
  void _persist() {
    final snapshot = IreneArchive.fromJson(
      jsonDecode(jsonEncode(archive.toJson())),
    );
    _writing = _writing.then((_) async {
      try {
        await store.save(snapshot);
      } catch (e) {
        if (kDebugMode) debugPrint('Irene history not saved: $e');
      }
    });
  }

  /// Finishes pending writes (tests).
  Future<void> settled() => _writing;
}

final _histories = <String, IreneHistory>{};

/// The signed-in account's id, or null.
final ireneUidProvider = StreamProvider<String?>(
  (ref) => FirebaseAuth.instance.authStateChanges().map((u) => u?.uid),
);

/// Makes the store for an account; tests swap in [MemoryIreneHistoryStore].
final ireneHistoryStoreProvider = Provider<IreneHistoryStore Function(String?)>(
  (ref) =>
      (uid) =>
          uid == null ? MemoryIreneHistoryStore() : DeviceIreneHistoryStore(uid),
);

/// The clock Irene's screens read; tests fix it.
final ireneClockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// The history of whoever is signed in, loaded once per account.
final ireneHistoryProvider = FutureProvider<IreneHistory>((ref) async {
  final uid = await ref.watch(ireneUidProvider.future);
  final key = uid ?? '';
  final history = _histories[key] ??= IreneHistory(
    ref.read(ireneHistoryStoreProvider)(uid),
    clock: ref.read(ireneClockProvider),
  );
  return history.load();
});

/// Forgets the loaded histories (tests, sign-out of a deleted account).
void resetIreneHistories() => _histories.clear();
