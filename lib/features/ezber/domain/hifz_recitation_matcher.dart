import 'dart:math';
import '../../../core/services/quran_page_repository.dart';
import 'hifz_fsrs_models.dart';

/// Status of each Mushaf word evaluated against Arabic STT transcript.
enum HifzWordEvalStatus { pending, matched, missed }

/// Word-level alignment result for a recited Quran page.
class HifzEvaluatedWord {
  final int globalIndex;
  final int ayahNumber;
  final int surahId;
  final String originalWord;
  final String normalizedWord;
  final HifzWordEvalStatus status;

  const HifzEvaluatedWord({
    required this.globalIndex,
    required this.ayahNumber,
    required this.surahId,
    required this.originalWord,
    required this.normalizedWord,
    required this.status,
  });

  HifzEvaluatedWord copyWith({HifzWordEvalStatus? status}) => HifzEvaluatedWord(
        globalIndex: globalIndex,
        ayahNumber: ayahNumber,
        surahId: surahId,
        originalWord: originalWord,
        normalizedWord: normalizedWord,
        status: status ?? this.status,
      );
}

/// Complete Dijital Hoca evaluation report including FSRS grade recommendation.
class HifzRecitationReport {
  final List<HifzEvaluatedWord> words;
  final int matchedCount;
  final int missedCount;
  final int pendingCount;
  final double accuracyPercent;
  final List<int> mistakeAyahs;
  final HifzReviewGrade suggestedGrade;
  final String feedbackMessage;
  final int reachedCursor;

  const HifzRecitationReport({
    required this.words,
    required this.matchedCount,
    required this.missedCount,
    required this.pendingCount,
    required this.accuracyPercent,
    required this.mistakeAyahs,
    required this.suggestedGrade,
    required this.feedbackMessage,
    required this.reachedCursor,
  });
}

/// Aligns recognized Arabic STT transcripts against Uthmani/Diyanet Quran verses.
abstract final class HifzRecitationMatcher {
  static final RegExp _diacriticsAndMarks =
      RegExp(r'[\u064B-\u065F\u0670\u06D6-\u06ED\u0640\u200B-\u200F]');
  static final RegExp _punctuationAndDigits =
      RegExp(r'[0-9\u0660-\u0669۝۞\uFD3E\uFD3F﴿﴾\.,،؛:!\?ـ\(\)\[\]]');

  static const Map<String, String> _uthmaniAliases = {
    'الرحمن': 'الرحمان',
    'الصلوه': 'الصلاه',
    'الزكوه': 'الزكاه',
    'الحيوه': 'الحياه',
    'سموات': 'سماوات',
    'السموات': 'السماوات',
    'العلمين': 'العالمين',
    'ملك': 'مالك',
    'ذلك': 'ذالك',
    'هذا': 'هاذا',
    'هذان': 'هاذان',
    'لكن': 'لاكن',
    'اولئك': 'اولائك',
    'اوليك': 'اولائك',
    'الشيطن': 'الشيطان',
  };

  /// Normalizes Quranic Arabic text by stripping tashkeel and mapping Uthmani spelling.
  static String normalizeQuranicArabic(String input) {
    final cleaned = input
        .replaceAll(_diacriticsAndMarks, '')
        .replaceAll(_punctuationAndDigits, ' ')
        .replaceAll(RegExp(r'[أإآٱ]'), 'ا')
        .replaceAll('ى', 'ي')
        .replaceAll('ة', 'ه')
        .replaceAll('ؤ', 'و')
        .replaceAll('ئ', 'ي')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (cleaned.isEmpty) return '';

    final canonical = cleaned
        .split(' ')
        .where((w) => w.isNotEmpty)
        .map((w) => _uthmaniAliases[w] ?? w)
        .join(' ');
    return canonical;
  }

  /// Computes normalized similarity score (0.0..1.0) between two Arabic tokens.
  static double wordSimilarity(String a, String b) {
    final normA = normalizeQuranicArabic(a);
    final normB = normalizeQuranicArabic(b);
    if (normA.isEmpty || normB.isEmpty) return 0.0;
    if (normA == normB) return 1.0;
    final maxLen = max(normA.length, normB.length);
    if (maxLen == 0) return 0.0;
    final dist = _levenshtein(normA, normB);
    return (1.0 - (dist / maxLen)).clamp(0.0, 1.0);
  }

  /// Evaluates spoken [transcript] sequentially against ordered [verses].
  static HifzRecitationReport evaluate({
    required List<QuranAyatModel> verses,
    required String transcript,
    bool isFinalEvaluation = false,
  }) {
    final targetWords = <HifzEvaluatedWord>[];
    var cursor = 0;
    for (final verse in verses) {
      final rawTokens = verse.ayetText
          .split(RegExp(r'\s+'))
          .where((t) => t.trim().isNotEmpty);
      for (final raw in rawTokens) {
        final norm = normalizeQuranicArabic(raw);
        if (norm.isEmpty) continue;
        targetWords.add(
          HifzEvaluatedWord(
            globalIndex: cursor++,
            ayahNumber: verse.ayetId,
            surahId: verse.sureId,
            originalWord: raw,
            normalizedWord: norm,
            status: HifzWordEvalStatus.pending,
          ),
        );
      }
    }

    final spokenTokens = normalizeQuranicArabic(transcript)
        .split(' ')
        .where((t) => t.isNotEmpty)
        .toList();

    final evaluated = List<HifzEvaluatedWord>.from(targetWords);
    var targetIdx = 0;
    const maxLookahead = 4;

    for (final spoken in spokenTokens) {
      if (targetIdx >= evaluated.length) break;
      final limit = min(targetIdx + maxLookahead, evaluated.length - 1);
      int? matchIdx;
      for (var i = targetIdx; i <= limit; i++) {
        final expected = evaluated[i].normalizedWord;
        final minScore = expected.length <= 2
            ? 1.0
            : expected.length == 3
                ? 0.66
                : 0.72;
        if (_similarityNorm(spoken, expected) >= minScore) {
          matchIdx = i;
          break;
        }
      }
      if (matchIdx != null) {
        for (var skip = targetIdx; skip < matchIdx; skip++) {
          evaluated[skip] = evaluated[skip].copyWith(status: HifzWordEvalStatus.missed);
        }
        evaluated[matchIdx] = evaluated[matchIdx].copyWith(status: HifzWordEvalStatus.matched);
        targetIdx = matchIdx + 1;
      }
    }

    if (isFinalEvaluation && spokenTokens.isNotEmpty && targetIdx < evaluated.length) {
      for (var i = targetIdx; i < evaluated.length; i++) {
        evaluated[i] = evaluated[i].copyWith(status: HifzWordEvalStatus.missed);
      }
    }

    var matched = 0;
    var missed = 0;
    var pending = 0;
    final mistakeAyahSet = <int>{};
    for (final w in evaluated) {
      switch (w.status) {
        case HifzWordEvalStatus.matched:
          matched++;
        case HifzWordEvalStatus.missed:
          missed++;
          mistakeAyahSet.add(w.ayahNumber);
        case HifzWordEvalStatus.pending:
          pending++;
      }
    }

    final totalWords = evaluated.length;
    final liveEvaluated = matched + missed;
    final double accuracy;
    if (totalWords == 0) {
      accuracy = 0.0;
    } else if (isFinalEvaluation) {
      accuracy = (matched / totalWords) * 100.0;
    } else {
      accuracy = liveEvaluated == 0 ? 0.0 : (matched / liveEvaluated) * 100.0;
    }

    final mistakeAyahs = mistakeAyahSet.toList()..sort();
    final suggestedGrade = _suggestGrade(accuracy: accuracy, missedCount: missed);
    final feedback = _buildFeedback(
      grade: suggestedGrade,
      accuracy: accuracy,
      mistakeCount: mistakeAyahs.length,
      hasTranscript: spokenTokens.isNotEmpty,
    );

    return HifzRecitationReport(
      words: evaluated,
      matchedCount: matched,
      missedCount: missed,
      pendingCount: pending,
      accuracyPercent: accuracy.clamp(0.0, 100.0),
      mistakeAyahs: mistakeAyahs,
      suggestedGrade: suggestedGrade,
      feedbackMessage: feedback,
      reachedCursor: targetIdx,
    );
  }

  static HifzReviewGrade _suggestGrade({
    required double accuracy,
    required int missedCount,
  }) {
    if (accuracy >= 95.0 && missedCount == 0) return HifzReviewGrade.easy;
    if (accuracy >= 85.0) return HifzReviewGrade.good;
    if (accuracy >= 65.0) return HifzReviewGrade.hard;
    return HifzReviewGrade.again;
  }

  static String _buildFeedback({
    required HifzReviewGrade grade,
    required double accuracy,
    required int mistakeCount,
    required bool hasTranscript,
  }) {
    if (!hasTranscript) {
      return 'Mikrofona dokunup sayfayı ezberden okuyun veya metinle değerlendirin.';
    }
    final pct = accuracy.round();
    return switch (grade) {
      HifzReviewGrade.easy => 'Maşallah! %$pct isabetle akıcı ve tereddütsüz okudunuz.',
      HifzReviewGrade.good =>
        'Güzel okuyuş (%$pct). ${mistakeCount > 0 ? "$mistakeCount ayette ufak takılma not edildi." : ""}',
      HifzReviewGrade.hard =>
        'Orta düzey (%$pct). $mistakeCount ayet Hata Defteri\'ne işlenmeye hazır.',
      HifzReviewGrade.again =>
        'Sayfa henüz ham (%$pct). Sesli dinleme ve Atölye tekrarı önerilir.',
    };
  }

  static double _similarityNorm(String normA, String normB) {
    if (normA == normB) return 1.0;
    final maxLen = max(normA.length, normB.length);
    if (maxLen == 0) return 0.0;
    return (1.0 - (_levenshtein(normA, normB) / maxLen)).clamp(0.0, 1.0);
  }

  static int _levenshtein(String a, String b) {
    final m = a.length;
    final n = b.length;
    if (m == 0) return n;
    if (n == 0) return m;
    var prev = List<int>.generate(n + 1, (j) => j);
    var curr = List<int>.filled(n + 1, 0);
    for (var i = 1; i <= m; i++) {
      curr[0] = i;
      for (var j = 1; j <= n; j++) {
        final cost = a.codeUnitAt(i - 1) == b.codeUnitAt(j - 1) ? 0 : 1;
        curr[j] = min(min(curr[j - 1] + 1, prev[j] + 1), prev[j - 1] + cost);
      }
      final tmp = prev;
      prev = curr;
      curr = tmp;
    }
    return prev[n];
  }
}
