import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:get_storage/get_storage.dart';
import 'package:mindmate_core/mindmate_core.dart';

import '../checkin/checkin_store.dart';

/// Where Irene's one setting is kept on the phone.
abstract interface class IreneSettingsStore {
  bool? readSeesPattern();
  void writeSeesPattern(bool value);
}

class DeviceIreneSettingsStore implements IreneSettingsStore {
  static const key = 'mm_irene_sees_pattern';
  final _box = GetStorage();

  @override
  bool? readSeesPattern() => _box.read<bool>(key);

  @override
  void writeSeesPattern(bool value) => _box.write(key, value);
}

final ireneSettingsStoreProvider = Provider<IreneSettingsStore>(
  (ref) => DeviceIreneSettingsStore(),
);

/// Whether Irene may see a short summary of recent check-ins. Off until the
/// person turns it on in About Irene.
class IreneSeesPattern extends Notifier<bool> {
  @override
  bool build() => ref.read(ireneSettingsStoreProvider).readSeesPattern() ?? false;

  void set(bool value) {
    state = value;
    ref.read(ireneSettingsStoreProvider).writeSeesPattern(value);
  }
}

final ireneSeesPatternProvider = NotifierProvider<IreneSeesPattern, bool>(
  IreneSeesPattern.new,
);

/// The exact text Irene would be given about recent check-ins, or null.
/// Shown to the person before anything is sent.
final ireneContextPreviewProvider = Provider<String?>((ref) {
  final checkins = ref.watch(recentCheckinsProvider).valueOrNull ?? const [];
  return ireneContextSummary(checkins, DateTime.now());
});

/// What is sent: the preview, only while the setting is on.
final ireneContextProvider = Provider<String?>((ref) {
  if (!ref.watch(ireneSeesPatternProvider)) return null;
  return ref.watch(ireneContextPreviewProvider);
});

/// Irene's written-ahead replies, bundled with the app (shared/irene).
final steadyBankProvider = FutureProvider<SteadyBank?>((ref) async {
  try {
    final raw = await rootBundle.loadString('shared/irene/responses.json');
    return SteadyBank.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  } catch (_) {
    return null;
  }
});
