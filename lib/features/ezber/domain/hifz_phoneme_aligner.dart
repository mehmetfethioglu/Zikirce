import 'dart:math';
import '../../../core/services/quran_page_repository.dart';
import 'hifz_fsrs_models.dart';
import 'hifz_phoneme_qps_extractor.dart';
import 'hifz_recitation_models.dart';

export 'hifz_phoneme_qps_extractor.dart' show ExpectedWordQps;

/// Pure-Dart QPS phoneme-to-Mushaf-word alignment and harakah/tajweed diagnostic analyzer.
abstract final class HifzPhonemeAligner {
  static ExpectedWordQps uthmaniToExpectedQps(String rawWord) =>
      HifzPhonemeQpsExtractor.uthmaniToExpectedQps(rawWord);

  static String extractConsonantSkeleton(String qps) =>
      HifzPhonemeQpsExtractor.extractConsonantSkeleton(qps);

  /// Aligns continuous space-free QPS [phonemeStream] monotonically against Mushaf [verses].
  static HifzRecitationReport evaluatePhonemes({
    required List<QuranAyatModel> verses,
    required String phonemeStream,
    bool isFinalEvaluation = false,
  }) {
    final targets = <_TargetToken>[];
    var cursor = 0;
    for (final verse in verses) {
      for (final raw in verse.ayetText.split(RegExp(r'\s+'))) {
        if (raw.trim().isEmpty) continue;
        final qps = HifzPhonemeQpsExtractor.uthmaniToExpectedQps(raw);
        if (qps.consonantSkeleton.isEmpty && qps.expectedPhonemes.isEmpty) continue;
        targets.add(
          _TargetToken(
            word: HifzEvaluatedWord(
              globalIndex: cursor++,
              ayahNumber: verse.ayetId,
              surahId: verse.sureId,
              originalWord: raw,
              normalizedWord: qps.consonantSkeleton.isNotEmpty
                  ? qps.consonantSkeleton
                  : qps.expectedPhonemes,
              status: HifzWordEvalStatus.pending,
            ),
            qps: qps,
          ),
        );
      }
    }

    final cleanStream = HifzPhonemeQpsExtractor.stripSkips(phonemeStream);
    final streamSkeleton = _IndexedSkeleton.fromQps(cleanStream);
    final evaluated = targets.map((t) => t.word).toList();

    var skelPos = 0;
    var targetIdx = 0;
    const maxLookahead = 3;

    while (targetIdx < targets.length && skelPos < streamSkeleton.skeleton.length) {
      _MatchCandidate? best;
      final endIdx = min(targetIdx + maxLookahead, targets.length - 1);
      for (var ti = targetIdx; ti <= endIdx; ti++) {
        final expectedSkel = targets[ti].qps.consonantSkeleton;
        if (expectedSkel.isEmpty) continue;
        final candidate = _findBestWindow(
          streamSkeleton.skeleton,
          skelPos,
          expectedSkel,
          maxShift: ti == targetIdx ? 4 : 6,
        );
        if (candidate != null) {
          final adjusted = candidate.score - ((ti - targetIdx) * 0.14);
          if (best == null || adjusted > best.adjustedScore) {
            best = _MatchCandidate(
              targetIdx: ti,
              startSkel: candidate.start,
              endSkel: candidate.end,
              adjustedScore: adjusted,
            );
          }
          if (ti == targetIdx && candidate.score >= 0.90) break;
        }
      }

      if (best == null) {
        if (isFinalEvaluation) {
          evaluated[targetIdx] = evaluated[targetIdx].copyWith(
            status: HifzWordEvalStatus.missed,
            errorKind: HifzWordErrorKind.substituted,
            heardWord: _sliceRaw(cleanStream, streamSkeleton, skelPos, skelPos + 3),
          );
          targetIdx++;
          skelPos = min(streamSkeleton.skeleton.length, skelPos + 2);
          continue;
        }
        break;
      }

      for (var skip = targetIdx; skip < best.targetIdx; skip++) {
        evaluated[skip] = evaluated[skip].copyWith(
          status: HifzWordEvalStatus.missed,
          errorKind: HifzWordErrorKind.omitted,
        );
      }

      final heardSlice = _sliceRaw(cleanStream, streamSkeleton, best.startSkel, best.endSkel);
      final issues = _diagnoseWord(targets[best.targetIdx].qps, heardSlice);
      evaluated[best.targetIdx] = evaluated[best.targetIdx].copyWith(
        status: HifzWordEvalStatus.matched,
        heardWord: heardSlice,
        phonemeIssues: issues,
      );
      targetIdx = best.targetIdx + 1;
      skelPos = best.endSkel;
    }

    if (isFinalEvaluation && cleanStream.isNotEmpty && targetIdx < evaluated.length) {
      for (var i = targetIdx; i < evaluated.length; i++) {
        evaluated[i] = evaluated[i].copyWith(
          status: HifzWordEvalStatus.missed,
          errorKind: HifzWordErrorKind.omitted,
        );
      }
    }

    return _summarize(evaluated, targetIdx, cleanStream.isNotEmpty, isFinalEvaluation);
  }

  static List<HifzPhonemeIssue> _diagnoseWord(ExpectedWordQps expected, String heard) {
    final issues = <HifzPhonemeIssue>[];
    if (heard.isEmpty) return issues;

    final heardSkel = HifzPhonemeQpsExtractor.extractConsonantSkeleton(heard);
    if (expected.consonantSkeleton.isNotEmpty &&
        heardSkel.isNotEmpty &&
        heardSkel != expected.consonantSkeleton) {
      final sim = _similarity(expected.consonantSkeleton, heardSkel);
      if (sim < 0.92 && sim >= 0.55) {
        issues.add(
          HifzPhonemeIssue(
            kind: HifzPhonemeIssueKind.makhrajOrLetter,
            title: 'Harf / Mahreç Farkı',
            detail: 'Beklenen harf dizilimiyle duyulan ses arasında küçük fark var.',
            expected: expected.consonantSkeleton,
            heard: heardSkel,
          ),
        );
      }
    }

    final heardHarakah =
        HifzPhonemeQpsExtractor.extractMatching(heard, HifzPhonemeQpsExtractor.vowelMarks);
    if (expected.expectedHarakah.isNotEmpty && heardHarakah.isNotEmpty) {
      if (_similarity(expected.expectedHarakah, heardHarakah) < 0.65) {
        issues.add(
          HifzPhonemeIssue(
            kind: HifzPhonemeIssueKind.harakah,
            title: 'Hareke Uyarısı',
            detail: 'Kısa ünlü (üstün/esre/ötre) eşleşmesi zayıf algılandı.',
            expected: expected.expectedHarakah,
            heard: heardHarakah,
          ),
        );
      }
    }

    if (expected.expectsMadd &&
        !HifzPhonemeQpsExtractor.containsAny(heard, HifzPhonemeQpsExtractor.maddChars)) {
      issues.add(
        HifzPhonemeIssue(
          kind: HifzPhonemeIssueKind.madd,
          title: 'Med (Uzatma) Uyarısı',
          detail: 'Beklenen uzatma sesi net algılanamadı.',
          expected: expected.expectedPhonemes,
          heard: heard,
        ),
      );
    }

    if (expected.expectsGhunnah &&
        !HifzPhonemeQpsExtractor.containsAny(heard, HifzPhonemeQpsExtractor.ghunnahChars)) {
      issues.add(
        HifzPhonemeIssue(
          kind: HifzPhonemeIssueKind.ghunnah,
          title: 'Ğunne / Şedde Uyarısı',
          detail: 'Genizden gelen ğunne sesi algılanmadı.',
          expected: expected.expectedPhonemes,
          heard: heard,
        ),
      );
    }
    return issues;
  }

  static HifzRecitationReport _summarize(
    List<HifzEvaluatedWord> evaluated,
    int targetIdx,
    bool hasStream,
    bool isFinalEvaluation,
  ) {
    var matched = 0;
    var missed = 0;
    var omitted = 0;
    var substituted = 0;
    var pending = 0;
    var issueCount = 0;
    final mistakeAyahSet = <int>{};
    for (final w in evaluated) {
      issueCount += w.phonemeIssues.length;
      switch (w.status) {
        case HifzWordEvalStatus.matched:
          matched++;
        case HifzWordEvalStatus.missed:
          missed++;
          if (w.errorKind == HifzWordErrorKind.substituted) {
            substituted++;
          } else {
            omitted++;
          }
          mistakeAyahSet.add(w.ayahNumber);
        case HifzWordEvalStatus.pending:
          pending++;
      }
    }
    final total = evaluated.length;
    final live = matched + missed;
    final accuracy = total == 0
        ? 0.0
        : (isFinalEvaluation ? (matched / total) * 100.0 : (live == 0 ? 0.0 : (matched / live) * 100.0));
    final grade = accuracy >= 95.0 && missed == 0 && issueCount == 0
        ? HifzReviewGrade.easy
        : (accuracy >= 85.0
            ? HifzReviewGrade.good
            : (accuracy >= 65.0 ? HifzReviewGrade.hard : HifzReviewGrade.again));
    final mistakeAyahs = mistakeAyahSet.toList()..sort();
    final msg = !hasStream
        ? 'Mikrofona dokunup sayfayı okuyun; Muaalem yerel fonem takibi hazır.'
        : 'Fonem analizi (%${accuracy.round()}): $matched doğru, $missed eksik/hata, $issueCount hareke/tecvid notu.';
    return HifzRecitationReport(
      words: evaluated,
      matchedCount: matched,
      missedCount: missed,
      pendingCount: pending,
      accuracyPercent: accuracy.clamp(0.0, 100.0),
      mistakeAyahs: mistakeAyahs,
      suggestedGrade: grade,
      feedbackMessage: msg,
      reachedCursor: targetIdx,
      omittedCount: omitted,
      substitutedCount: substituted,
      phonemeIssueCount: issueCount,
    );
  }

  static _WindowMatch? _findBestWindow(
    String stream,
    int startPos,
    String expected, {
    required int maxShift,
  }) {
    final minLen = max(1, expected.length - 1);
    final maxLen = expected.length + 2;
    final minScore = expected.length <= 2 ? 0.65 : 0.62;
    _WindowMatch? best;
    for (var s = startPos; s <= min(startPos + maxShift, stream.length - 1); s++) {
      for (var len = minLen; len <= maxLen; len++) {
        final end = s + len;
        if (end > stream.length) break;
        final score = _similarity(expected, stream.substring(s, end));
        if (score >= minScore && (best == null || score > best.score)) {
          best = _WindowMatch(start: s, end: end, score: score);
        }
      }
    }
    return best;
  }

  static String _sliceRaw(String raw, _IndexedSkeleton idx, int startSkel, int endSkel) {
    if (idx.positions.isEmpty || startSkel >= idx.positions.length) return '';
    final rawStart = idx.positions[startSkel];
    final rawEnd = endSkel < idx.positions.length ? idx.positions[endSkel] : raw.length;
    return rawEnd <= rawStart ? '' : raw.substring(rawStart, rawEnd);
  }

  static double _similarity(String a, String b) {
    if (a == b) return 1.0;
    final maxLen = max(a.length, b.length);
    if (maxLen == 0) return 0.0;
    var prev = List<int>.generate(b.length + 1, (j) => j);
    var curr = List<int>.filled(b.length + 1, 0);
    for (var i = 1; i <= a.length; i++) {
      curr[0] = i;
      for (var j = 1; j <= b.length; j++) {
        final cost = a.codeUnitAt(i - 1) == b.codeUnitAt(j - 1) ? 0 : 1;
        curr[j] = min(min(curr[j - 1] + 1, prev[j] + 1), prev[j - 1] + cost);
      }
      final tmp = prev;
      prev = curr;
      curr = tmp;
    }
    return (1.0 - (prev[b.length] / maxLen)).clamp(0.0, 1.0);
  }
}

class _TargetToken {
  final HifzEvaluatedWord word;
  final ExpectedWordQps qps;
  const _TargetToken({required this.word, required this.qps});
}

class _IndexedSkeleton {
  final String skeleton;
  final List<int> positions;
  const _IndexedSkeleton(this.skeleton, this.positions);

  factory _IndexedSkeleton.fromQps(String qps) {
    final buf = StringBuffer();
    final pos = <int>[];
    for (var i = 0; i < qps.length; i++) {
      final ch = qps[i];
      if (HifzPhonemeQpsExtractor.consonants.contains(ch)) {
        buf.write(ch);
        pos.add(i);
      }
    }
    return _IndexedSkeleton(buf.toString(), pos);
  }
}

class _WindowMatch {
  final int start;
  final int end;
  final double score;
  const _WindowMatch({required this.start, required this.end, required this.score});
}

class _MatchCandidate {
  final int targetIdx;
  final int startSkel;
  final int endSkel;
  final double adjustedScore;
  const _MatchCandidate({
    required this.targetIdx,
    required this.startSkel,
    required this.endSkel,
    required this.adjustedScore,
  });
}
