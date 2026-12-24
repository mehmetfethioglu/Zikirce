import 'hifz_fsrs_models.dart';

/// Status of each Mushaf word evaluated against Arabic STT or QPS phoneme output.
enum HifzWordEvalStatus { pending, matched, missed }

/// Three-way error category for missed Mushaf words.
enum HifzWordErrorKind { none, omitted, substituted }

/// Phoneme/tajweed diagnostic category produced by [HifzPhonemeAligner].
enum HifzPhonemeIssueKind { harakah, madd, ghunnah, makhrajOrLetter }

/// Fine-grained pronunciation/tajweed feedback item attached to an evaluated word.
class HifzPhonemeIssue {
  final HifzPhonemeIssueKind kind;
  final String title;
  final String detail;
  final String expected;
  final String heard;

  const HifzPhonemeIssue({
    required this.kind,
    required this.title,
    required this.detail,
    required this.expected,
    required this.heard,
  });
}

/// Word-level alignment result for a recited Quran page.
class HifzEvaluatedWord {
  final int globalIndex;
  final int ayahNumber;
  final int surahId;
  final String originalWord;
  final String normalizedWord;
  final HifzWordEvalStatus status;
  final HifzWordErrorKind errorKind;
  final String? heardWord;
  final List<HifzPhonemeIssue> phonemeIssues;

  const HifzEvaluatedWord({
    required this.globalIndex,
    required this.ayahNumber,
    required this.surahId,
    required this.originalWord,
    required this.normalizedWord,
    required this.status,
    this.errorKind = HifzWordErrorKind.none,
    this.heardWord,
    this.phonemeIssues = const <HifzPhonemeIssue>[],
  });

  bool get hasPhonemeIssues => phonemeIssues.isNotEmpty;

  HifzEvaluatedWord copyWith({
    HifzWordEvalStatus? status,
    HifzWordErrorKind? errorKind,
    String? heardWord,
    List<HifzPhonemeIssue>? phonemeIssues,
  }) =>
      HifzEvaluatedWord(
        globalIndex: globalIndex,
        ayahNumber: ayahNumber,
        surahId: surahId,
        originalWord: originalWord,
        normalizedWord: normalizedWord,
        status: status ?? this.status,
        errorKind: errorKind ?? this.errorKind,
        heardWord: heardWord ?? this.heardWord,
        phonemeIssues: phonemeIssues ?? this.phonemeIssues,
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
  final int omittedCount;
  final int substitutedCount;
  final List<String> extraWords;
  final int phonemeIssueCount;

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
    this.omittedCount = 0,
    this.substitutedCount = 0,
    this.extraWords = const <String>[],
    this.phonemeIssueCount = 0,
  });
}
