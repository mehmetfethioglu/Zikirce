/// Extracts Turkish cooking durations from recipe preparation step text.
class CookingTimerParser {
  const CookingTimerParser._();

  static final RegExp _combinedHourMinRegex = RegExp(
    r'(\d+)\s*(?:saat|sa)\s*(\d+)\s*(?:dk|dakika)',
    caseSensitive: false,
  );
  static final RegExp _hourRegex = RegExp(
    r'(\d+(?:[.,]\d+)?)\s*(?:-\s*\d+(?:[.,]\d+)?\s*)?(?:saat|sa)\b',
    caseSensitive: false,
  );
  static final RegExp _minuteRegex = RegExp(
    r'(\d+)\s*(?:-\s*\d+\s*)?(?:dk|dakika)\b',
    caseSensitive: false,
  );
  static final RegExp _secondRegex = RegExp(
    r'(\d+)\s*(?:-\s*\d+\s*)?(?:sn|saniye)\b',
    caseSensitive: false,
  );

  /// Extracts all distinct positive durations mentioned in [stepText] in order.
  /// For ranges like "10-15 dk", uses the lower bound (10 min) so food never burns.
  static List<Duration> extractAllDurations(String stepText) {
    if (stepText.trim().isEmpty) return const [];
    final found = <({int start, Duration duration})>[];

    for (final m in _combinedHourMinRegex.allMatches(stepText)) {
      final h = int.tryParse(m.group(1) ?? '');
      final min = int.tryParse(m.group(2) ?? '');
      if (h != null && min != null && (h > 0 || min > 0)) {
        found.add((start: m.start, duration: Duration(hours: h, minutes: min)));
      }
    }

    bool overlapsCombined(int pos) => found.any((e) => (pos - e.start).abs() < 16);

    for (final m in _hourRegex.allMatches(stepText)) {
      if (overlapsCombined(m.start)) continue;
      final raw = (m.group(1) ?? '').replaceAll(',', '.');
      final hours = double.tryParse(raw);
      if (hours != null && hours > 0) {
        found.add((
          start: m.start,
          duration: Duration(minutes: (hours * 60).round()),
        ));
      }
    }

    for (final m in _minuteRegex.allMatches(stepText)) {
      if (overlapsCombined(m.start)) continue;
      final mins = int.tryParse(m.group(1) ?? '');
      if (mins != null && mins > 0) {
        found.add((start: m.start, duration: Duration(minutes: mins)));
      }
    }

    for (final m in _secondRegex.allMatches(stepText)) {
      final secs = int.tryParse(m.group(1) ?? '');
      if (secs != null && secs > 0) {
        found.add((start: m.start, duration: Duration(seconds: secs)));
      }
    }

    found.sort((a, b) => a.start.compareTo(b.start));
    final seen = <int>{};
    final result = <Duration>[];
    for (final item in found) {
      if (seen.add(item.duration.inSeconds)) {
        result.add(item.duration);
      }
    }
    return result;
  }

  /// Returns the primary (first) duration in [stepText], if any.
  static Duration? extractPrimaryDuration(String stepText) {
    final all = extractAllDurations(stepText);
    return all.isEmpty ? null : all.first;
  }

  /// Formats [duration] as `HH:MM:SS` when >= 1 hour, else `MM:SS`.
  static String formatDuration(Duration duration) {
    final totalSec = duration.inSeconds < 0 ? 0 : duration.inSeconds;
    final hours = totalSec ~/ 3600;
    final mins = (totalSec % 3600) ~/ 60;
    final secs = totalSec % 60;
    final mStr = mins.toString().padLeft(2, '0');
    final sStr = secs.toString().padLeft(2, '0');
    if (hours > 0) {
      final hStr = hours.toString().padLeft(2, '0');
      return '$hStr:$mStr:$sStr';
    }
    return '$mStr:$sStr';
  }

  /// Returns a compact human-readable Turkish duration label (e.g. `"15 dk"`).
  static String formatChipLabel(Duration duration) {
    final totalSec = duration.inSeconds;
    if (totalSec <= 0) return '0 sn';
    if (totalSec < 60) return '$totalSec sn';
    final hours = totalSec ~/ 3600;
    final mins = (totalSec % 3600) ~/ 60;
    if (hours > 0 && mins > 0) return '$hours sa $mins dk';
    if (hours > 0) return '$hours saat';
    return '$mins dk';
  }
}
