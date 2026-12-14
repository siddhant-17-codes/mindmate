import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:logger/logger.dart';

import '../app/app_info.dart';

final Logger _logger = Logger();

/// What a check found.
sealed class UpdateResult {
  const UpdateResult();
}

/// The newest release is not newer than this one (or none exists yet).
class UpToDate extends UpdateResult {
  const UpToDate(this.current);
  final String current;
}

class UpdateAvailable extends UpdateResult {
  const UpdateAvailable({required this.version, required this.url});
  final String version;
  final Uri url;
}

/// No answer: offline, a slow network, or GitHub unreachable.
class UpdateUnknown extends UpdateResult {
  const UpdateUnknown();
}

/// "v1.2.3", "1.2.3+4" or "1.2.3-beta" as [1, 2, 3]; null if it is not one.
List<int>? parseVersion(String text) {
  final m = RegExp(r'^v?(\d+)\.(\d+)\.(\d+)').firstMatch(text.trim());
  if (m == null) return null;
  return [for (var i = 1; i <= 3; i++) int.parse(m[i]!)];
}

/// True when [candidate] is a higher version than [current].
bool isNewer(String candidate, String current) {
  final a = parseVersion(candidate);
  final b = parseVersion(current);
  if (a == null || b == null) return false;
  for (var i = 0; i < 3; i++) {
    if (a[i] != b[i]) return a[i] > b[i];
  }
  return false;
}

/// Asks GitHub for the latest release of MindMate. Sends nothing about the
/// person: an anonymous request to a public address.
class UpdateChecker {
  UpdateChecker({http.Client? client, this.current = appVersion})
    : _client = client ?? http.Client();

  final http.Client _client;
  final String current;

  Future<UpdateResult> check() async {
    try {
      final response = await _client
          .get(
            Uri.parse(releasesApi),
            headers: const {'accept': 'application/vnd.github+json'},
          )
          .timeout(const Duration(seconds: 8));
      // No release published yet.
      if (response.statusCode == 404) return UpToDate(current);
      if (response.statusCode != 200) return const UpdateUnknown();
      final body = jsonDecode(response.body);
      if (body is! Map<String, dynamic>) return const UpdateUnknown();
      final tag = body['tag_name'];
      if (tag is! String || parseVersion(tag) == null) {
        return const UpdateUnknown();
      }
      if (!isNewer(tag, current)) return UpToDate(current);
      final page = body['html_url'];
      final url = Uri.tryParse(page is String ? page : releasesPage);
      // Only ever send the person to GitHub.
      final safe = url != null && url.scheme == 'https' && url.host == 'github.com'
          ? url
          : Uri.parse(releasesPage);
      return UpdateAvailable(version: tag.replaceFirst(RegExp('^v'), ''), url: safe);
    } catch (e) {
      _logger.w('Update check failed', error: e);
      return const UpdateUnknown();
    }
  }
}

final updateCheckerProvider = Provider<UpdateChecker>((ref) => UpdateChecker());
