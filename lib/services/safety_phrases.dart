import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:mindmate_core/mindmate_core.dart';

/// Loads the on-device safety phrases (the same file the server uses).
/// Null if they cannot be read: callers then skip the on-device check and
/// the server-side checks still apply where there is one.
Future<SafetyRules?> loadSafetyRules() async {
  try {
    final raw = await rootBundle.loadString('shared/safety/phrases.json');
    return SafetyRules.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  } catch (_) {
    return null;
  }
}
