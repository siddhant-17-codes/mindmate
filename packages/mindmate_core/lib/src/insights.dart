/// Personal insights computed from the user's own data. Each insight is only
/// produced when there is enough data, and carries its sample sizes so the
/// app can be honest about confidence.
library;

import 'dart:math' as math;

class CheckinPoint {
  const CheckinPoint({
    required this.mood,
    this.sleepHours,
    this.tags = const [],
  });
  final int mood;
  final double? sleepHours;
  final List<String> tags;
}

class ToolSession {
  const ToolSession(this.tool, this.moodBefore, this.moodAfter);
  final String tool;
  final int moodBefore;
  final int moodAfter;
  int get delta => moodAfter - moodBefore;
}

class ToolEffect {
  const ToolEffect(this.tool, this.sessions, this.meanDelta, this.score);
  final String tool;
  final int sessions;

  /// Plain average change in mood after using the tool.
  final double meanDelta;

  /// Shrunk towards zero so one lucky session doesn't top the list.
  final double score;
}

class TagEffect {
  const TagEffect(this.tag, this.withTag, this.without, this.difference);
  final String tag;
  final int withTag;
  final int without;

  /// Average mood on days with the tag minus days without it.
  final double difference;
}

class SleepInsight {
  const SleepInsight(this.days, this.correlation, this.shortSleepDifference);
  final int days;

  /// Pearson correlation between sleep hours and mood (-1..1).
  final double correlation;

  /// Average mood after < 6 h sleep minus after >= 6 h, when both groups
  /// have at least 5 days; otherwise null.
  final double? shortSleepDifference;
}

double _mean(Iterable<num> xs) {
  var s = 0.0;
  var n = 0;
  for (final x in xs) {
    s += x.toDouble();
    n++;
  }
  return s / n;
}

class Insights {
  const Insights({this.minSessions = 3, this.shrinkage = 2, this.minDays = 14});

  final int minSessions;
  final int shrinkage;
  final int minDays;

  /// "What works for you": tools ranked by how much mood improved after them.
  List<ToolEffect> toolEffects(List<ToolSession> sessions) {
    final byTool = <String, List<int>>{};
    for (final s in sessions) {
      byTool.putIfAbsent(s.tool, () => []).add(s.delta);
    }
    final out = <ToolEffect>[
      for (final e in byTool.entries)
        if (e.value.length >= minSessions)
          ToolEffect(
            e.key,
            e.value.length,
            _mean(e.value),
            e.value.fold<int>(0, (a, b) => a + b) /
                (e.value.length + shrinkage),
          ),
    ];
    out.sort((a, b) {
      final c = b.score.compareTo(a.score);
      return c != 0 ? c : a.tool.compareTo(b.tool);
    });
    return out;
  }

  /// How sleep relates to mood. Null without enough data or variation.
  SleepInsight? sleep(List<CheckinPoint> checkins) {
    final pts = [
      for (final c in checkins)
        if (c.sleepHours != null) (c.sleepHours!, c.mood.toDouble()),
    ];
    if (pts.length < minDays) return null;
    final mx = _mean(pts.map((p) => p.$1));
    final my = _mean(pts.map((p) => p.$2));
    var sxy = 0.0, sxx = 0.0, syy = 0.0;
    for (final (x, y) in pts) {
      sxy += (x - mx) * (y - my);
      sxx += (x - mx) * (x - mx);
      syy += (y - my) * (y - my);
    }
    if (sxx == 0 || syy == 0) return null;
    final r = sxy / math.sqrt(sxx * syy);
    final short = [
      for (final p in pts)
        if (p.$1 < 6) p.$2,
    ];
    final enough = [
      for (final p in pts)
        if (p.$1 >= 6) p.$2,
    ];
    final diff =
        short.length >= 5 && enough.length >= 5
            ? _mean(short) - _mean(enough)
            : null;
    return SleepInsight(pts.length, r, diff);
  }

  /// Tags associated with higher or lower mood, largest effects first.
  List<TagEffect> tagEffects(List<CheckinPoint> checkins, {int minEach = 5}) {
    final tags = {for (final c in checkins) ...c.tags};
    final out = <TagEffect>[];
    for (final tag in tags) {
      final withT = [
        for (final c in checkins)
          if (c.tags.contains(tag)) c.mood,
      ];
      final without = [
        for (final c in checkins)
          if (!c.tags.contains(tag)) c.mood,
      ];
      if (withT.length < minEach || without.length < minEach) continue;
      out.add(
        TagEffect(
          tag,
          withT.length,
          without.length,
          _mean(withT) - _mean(without),
        ),
      );
    }
    out.sort((a, b) {
      final c = b.difference.abs().compareTo(a.difference.abs());
      return c != 0 ? c : a.tag.compareTo(b.tag);
    });
    return out;
  }
}
