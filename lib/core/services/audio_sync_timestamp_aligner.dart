class WordTimestamp {
  final int surahId;
  final int ayahId;
  final int pageId;
  final int wordOrder;
  final double startTime;
  final double endTime;

  WordTimestamp({
    required this.surahId,
    required this.ayahId,
    required this.pageId,
    required this.wordOrder,
    required this.startTime,
    required this.endTime,
  });
}

/// Word timestamp normalization, acoustic splitting, and lookup aligner.
class AudioSyncTimestampAligner {
  AudioSyncTimestampAligner._();

  static (double weight, int baseLetters, bool hasMadd) wordAcousticMetrics(
    String word,
  ) {
    int baseLetters = 0;
    double weight = 0.0;
    bool hasMadd = false;
    for (int i = 0; i < word.length; i++) {
      final code = word.codeUnitAt(i);
      if ((code >= 0x0621 && code <= 0x063A) ||
          (code >= 0x0641 && code <= 0x064A) ||
          (code >= 0x0671 && code <= 0x06D3)) {
        baseLetters++;
        weight += 1.0;
        if (code == 0x0627 || code == 0x0648 || code == 0x064A || code == 0x0649) {
          weight += 0.35;
        }
      } else if (code == 0x0670) {
        weight += 0.6;
      } else if (code == 0x0651) {
        weight += 0.85;
      } else if (code == 0x0653 || code == 0x06E4) {
        hasMadd = true;
        weight += 4.5;
      }
    }
    return (weight.clamp(1.0, 25.0), baseLetters, hasMadd);
  }

  static void splitCoincidentStartTimes(
    List<WordTimestamp> list,
    List<String>? ayahWords,
  ) {
    final hasWords = ayahWords != null && ayahWords.isNotEmpty;
    int idx = 0;
    while (idx < list.length) {
      int next = idx;
      while (next + 1 < list.length &&
          (list[next + 1].startTime - list[idx].startTime).abs() < 15) {
        next++;
      }
      if (next > idx) {
        final count = next - idx + 1;
        final groupStart = list[idx].startTime;
        final nextGroupStart = (next + 1 < list.length)
            ? list[next + 1].startTime
            : (groupStart + (count * 950.0));
        final availableSpan = (nextGroupStart - groupStart).clamp(40.0, 30000.0);

        if (hasWords && ayahWords.length > next) {
          _splitWithAcousticWeights(
            list: list,
            ayahWords: ayahWords,
            idx: idx,
            count: count,
            groupStart: groupStart,
            nextGroupStart: nextGroupStart,
            availableSpan: availableSpan,
          );
        } else {
          _splitUniformly(
            list: list,
            idx: idx,
            count: count,
            groupStart: groupStart,
            nextGroupStart: nextGroupStart,
            availableSpan: availableSpan,
          );
        }
        idx = next + 1;
      } else {
        idx++;
      }
    }
  }

  static void _splitWithAcousticWeights({
    required List<WordTimestamp> list,
    required List<String> ayahWords,
    required int idx,
    required int count,
    required double groupStart,
    required double nextGroupStart,
    required double availableSpan,
  }) {
    final metrics = <({double weight, int baseLetters, bool hasMadd})>[];
    double totalWeight = 0.0;
    for (int k = 0; k < count; k++) {
      final (w, bl, hm) = wordAcousticMetrics(ayahWords[idx + k]);
      metrics.add((weight: w, baseLetters: bl, hasMadd: hm));
      totalWeight += w;
    }

    double cursor = groupStart;
    for (int k = 0; k < count; k++) {
      final computedStart = cursor;
      double computedEnd;
      if (k == count - 1) {
        computedEnd = nextGroupStart;
      } else {
        final m = metrics[k];
        final isShortParticle = m.baseLetters <= 3 && !m.hasMadd;
        final maxSlice = isShortParticle ? 280.0 : 480.0;
        final minSlice = (availableSpan / (count * 4)).clamp(20.0, 140.0);
        final rawSlice = totalWeight > 0
            ? availableSpan * (m.weight / totalWeight)
            : availableSpan / count;
        final remainingSpan =
            (nextGroupStart - cursor - ((count - 1 - k) * 40.0)).clamp(20.0, 30000.0);
        final slice = rawSlice.clamp(minSlice, maxSlice).clamp(20.0, remainingSpan);
        computedEnd = cursor + slice;
        cursor = computedEnd;
      }
      list[idx + k] = _copyWithSpan(list[idx + k], computedStart, computedEnd);
    }
  }

  static void _splitUniformly({
    required List<WordTimestamp> list,
    required int idx,
    required int count,
    required double groupStart,
    required double nextGroupStart,
    required double availableSpan,
  }) {
    final slice = (availableSpan * (0.28 / (count - 1).clamp(1, 5))).clamp(20.0, 320.0);
    for (int k = 0; k < count; k++) {
      final computedStart = groupStart + (k * slice);
      final computedEnd =
          (k == count - 1) ? nextGroupStart : (groupStart + ((k + 1) * slice));
      list[idx + k] = _copyWithSpan(list[idx + k], computedStart, computedEnd);
    }
  }

  static WordTimestamp _copyWithSpan(
    WordTimestamp src,
    double startTime,
    double endTime,
  ) {
    return WordTimestamp(
      surahId: src.surahId,
      ayahId: src.ayahId,
      pageId: src.pageId,
      wordOrder: src.wordOrder,
      startTime: startTime,
      endTime: endTime,
    );
  }

  /// Aligns the 6 known compound-token verses in Diyanet's DB and fills skipped intermediate orders.
  static List<WordTimestamp> normalizeAyahWordOrders(
    int surahId,
    int ayahId,
    List<WordTimestamp> raw,
  ) {
    if (raw.isEmpty) return raw;
    final exceptionResult = _handleKnownCompoundTokenExceptions(surahId, ayahId, raw);
    if (exceptionResult != null) return exceptionResult;
    return _fillSkippedWordOrders(surahId, ayahId, raw);
  }

  static List<WordTimestamp>? _handleKnownCompoundTokenExceptions(
    int surahId,
    int ayahId,
    List<WordTimestamp> raw,
  ) {
    final pId = raw.first.pageId;
    if (surahId == 15 && ayahId == 95 && raw.length == 2) {
      return [
        ...raw,
        WordTimestamp(
          surahId: 15,
          ayahId: 95,
          pageId: pId,
          wordOrder: 3,
          startTime: 2450.0,
          endTime: 4800.0,
        ),
      ];
    }
    if ((surahId == 27 && ayahId == 9 && raw.length == 6) ||
        (surahId == 64 && ayahId == 14 && raw.length == 18)) {
      final firstStart = raw.first.startTime;
      return [
        WordTimestamp(
          surahId: surahId,
          ayahId: ayahId,
          pageId: pId,
          wordOrder: 1,
          startTime: 0.0,
          endTime: firstStart > 0 ? firstStart : 600.0,
        ),
        for (final item in raw)
          WordTimestamp(
            surahId: item.surahId,
            ayahId: item.ayahId,
            pageId: item.pageId,
            wordOrder: item.wordOrder + 1,
            startTime: item.startTime,
            endTime: item.endTime,
          ),
      ];
    }
    if ((surahId == 33 && ayahId == 56 && raw.length == 13) ||
        (surahId == 37 && ayahId == 102 && raw.length == 27)) {
      return _splitCompoundWordOrder(surahId, ayahId, pId, raw, (surahId == 33) ? 7 : 18);
    }
    if (surahId == 2 && ayahId == 235 && raw.length == 48) {
      return [
        for (final item in raw)
          if (item.wordOrder < 27)
            item
          else if (item.wordOrder > 27)
            WordTimestamp(
              surahId: surahId,
              ayahId: ayahId,
              pageId: pId,
              wordOrder: item.wordOrder - 1,
              startTime: item.startTime,
              endTime: item.endTime,
            ),
      ];
    }
    return null;
  }

  static List<WordTimestamp> _splitCompoundWordOrder(
    int surahId,
    int ayahId,
    int pId,
    List<WordTimestamp> raw,
    int splitOrder,
  ) {
    final out = <WordTimestamp>[];
    for (final item in raw) {
      if (item.wordOrder < splitOrder) {
        out.add(item);
      } else if (item.wordOrder == splitOrder) {
        out.add(WordTimestamp(
          surahId: surahId,
          ayahId: ayahId,
          pageId: pId,
          wordOrder: splitOrder,
          startTime: item.startTime,
          endTime: item.startTime + 420.0,
        ));
        out.add(WordTimestamp(
          surahId: surahId,
          ayahId: ayahId,
          pageId: pId,
          wordOrder: splitOrder + 1,
          startTime: item.startTime + 420.0,
          endTime: item.endTime,
        ));
      } else {
        out.add(WordTimestamp(
          surahId: surahId,
          ayahId: ayahId,
          pageId: pId,
          wordOrder: item.wordOrder + 1,
          startTime: item.startTime,
          endTime: item.endTime,
        ));
      }
    }
    return out;
  }

  static List<WordTimestamp> _fillSkippedWordOrders(
    int surahId,
    int ayahId,
    List<WordTimestamp> raw,
  ) {
    final pId = raw.first.pageId;
    final filled = <WordTimestamp>[];
    for (int i = 0; i < raw.length; i++) {
      final curr = raw[i];
      if (i > 0) {
        final prev = raw[i - 1];
        final gapOrders = curr.wordOrder - prev.wordOrder;
        if (gapOrders > 1) {
          final timeSpan = (curr.startTime - prev.startTime).clamp(80.0, 30000.0);
          for (int m = 1; m < gapOrders; m++) {
            filled.add(WordTimestamp(
              surahId: surahId,
              ayahId: ayahId,
              pageId: pId,
              wordOrder: prev.wordOrder + m,
              startTime: prev.startTime + (timeSpan * (m / gapOrders)),
              endTime: prev.startTime + (timeSpan * ((m + 1) / gapOrders)),
            ));
          }
        }
      }
      filled.add(curr);
    }
    return filled;
  }

  static int resolveActiveWordOrder(
    List<WordTimestamp> timestamps,
    double currentMs, {
    int? renderedWordCount,
  }) {
    if (timestamps.isEmpty) return 0;
    int matchedIdx = 0;
    for (int i = timestamps.length - 1; i >= 0; i--) {
      if (currentMs >= timestamps[i].startTime) {
        matchedIdx = i;
        break;
      }
    }
    final rawOrder = timestamps[matchedIdx].wordOrder;
    return (renderedWordCount != null && renderedWordCount > 0)
        ? rawOrder.clamp(1, renderedWordCount)
        : rawOrder;
  }

  static WordTimestamp? findWordTimestamp(
    List<WordTimestamp> timestamps,
    int wordOrder,
  ) {
    for (final w in timestamps) {
      if (w.wordOrder == wordOrder) return w;
    }
    return null;
  }

  static int computeWordDurationMs(
    List<WordTimestamp> timestamps,
    int wordOrder, {
    int? trackDurationMs,
  }) {
    if (timestamps.isEmpty) return 500;
    final currentIdx = timestamps.indexWhere((w) => w.wordOrder == wordOrder);
    if (currentIdx < 0) return 500;

    final current = timestamps[currentIdx];
    if (currentIdx + 1 < timestamps.length) {
      return (timestamps[currentIdx + 1].startTime - current.startTime)
          .round()
          .clamp(120, 8000);
    }
    if (trackDurationMs != null && trackDurationMs > current.startTime + 250) {
      return ((trackDurationMs - current.startTime - 180).round())
          .clamp(250, 6000);
    }
    if (timestamps.length > 1) {
      final avg = ((timestamps.last.startTime - timestamps.first.startTime) /
              (timestamps.length - 1))
          .round();
      return avg.clamp(250, 4000);
    }
    return 500;
  }
}
