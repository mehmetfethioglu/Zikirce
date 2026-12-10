import 'dart:math' as math;
import 'hifz_fsrs_models.dart';
import 'hifz_fsrs_scheduler.dart';

/// Projected timeline and workload for a configured hifz curriculum.
class HifzCurriculumProjection {
  final int totalTargetPages;
  final int completedPages;
  final int remainingPages;
  final int estimatedStudyDays;
  final int estimatedCalendarDays;
  final DateTime projectedCompletionDate;
  final int estimatedDailyMinutes;

  const HifzCurriculumProjection({
    required this.totalTargetPages,
    required this.completedPages,
    required this.remainingPages,
    required this.estimatedStudyDays,
    required this.estimatedCalendarDays,
    required this.projectedCompletionDate,
    required this.estimatedDailyMinutes,
  });

  double get completionRatio =>
      totalTargetPages == 0 ? 0.0 : (completedPages / totalTargetPages).clamp(0.0, 1.0);
}

/// Pure calculator for hifz curriculum projections, Turkish dates, and pace labels.
abstract final class HifzCurriculumPlanner {
  static const List<double> paceOptions = [0.25, 0.5, 1.0, 2.0];
  static const List<int> studyDayOptions = [5, 6, 7];

  static const List<String> _trMonths = [
    'Ocak',
    'Şubat',
    'Mart',
    'Nisan',
    'Mayıs',
    'Haziran',
    'Temmuz',
    'Ağustos',
    'Eylül',
    'Ekim',
    'Kasım',
    'Aralık',
  ];

  static HifzCurriculumProjection calculateProjection({
    required HifzCurriculumConfig config,
    required Map<int, HifzPageStatus> statusesByPage,
    DateTime? now,
  }) {
    final clock = now ?? DateTime.now();
    final sequence = HifzFsrsScheduler.curriculumPageSequence(config);
    final totalTargetPages = sequence.length;
    final completedPages = sequence.where((pageId) {
      final status = statusesByPage[pageId];
      if (status == null) return false;
      return status.stage == HifzStage.pismis || status.stage == HifzStage.has;
    }).length;

    final remainingPages = math.max(0, totalTargetPages - completedPages);
    final safePace = config.dailyPacePages <= 0 ? 1.0 : config.dailyPacePages;
    final safeDaysPerWeek = config.studyDaysPerWeek.clamp(1, 7);

    final estimatedStudyDays =
        remainingPages == 0 ? 0 : (remainingPages / safePace).ceil();
    final estimatedCalendarDays = estimatedStudyDays == 0
        ? 0
        : (estimatedStudyDays * 7 / safeDaysPerWeek).ceil();
    final projectedDate = clock.add(Duration(days: estimatedCalendarDays));
    final dailyMinutes = (safePace * 10).round().clamp(5, 35) + 6;

    return HifzCurriculumProjection(
      totalTargetPages: totalTargetPages,
      completedPages: completedPages,
      remainingPages: remainingPages,
      estimatedStudyDays: estimatedStudyDays,
      estimatedCalendarDays: estimatedCalendarDays,
      projectedCompletionDate: projectedDate,
      estimatedDailyMinutes: dailyMinutes,
    );
  }

  static String formatTurkishDate(DateTime date) {
    final monthName = _trMonths[(date.month - 1).clamp(0, 11)];
    return '${date.day} $monthName ${date.year}';
  }

  static String paceLabel(double pace) {
    if (pace <= 0.25) return 'Çeyrek Sayfa (~4 ayet)';
    if (pace <= 0.5) return 'Yarım Sayfa (~7 satır)';
    if (pace <= 1.0) return '1 Sayfa (Klasik)';
    return '2 Sayfa (Yoğun)';
  }

  static String paceShortLabel(double pace) {
    if (pace <= 0.25) return '¼ Sayfa';
    if (pace <= 0.5) return '½ Sayfa';
    if (pace <= 1.0) return '1 Sayfa';
    return '2 Sayfa';
  }
}
