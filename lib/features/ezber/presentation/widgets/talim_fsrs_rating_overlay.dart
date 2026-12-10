import 'package:flutter/material.dart';
import '../../domain/hifz_fsrs_models.dart';
import '../../domain/hifz_fsrs_scheduler.dart';

/// End-of-session FSRS self-evaluation overlay replacing automatic Has promotion.
class TalimFsrsRatingOverlay extends StatelessWidget {
  final int pageNumber;
  final bool hasObjectiveScore;
  final int objectiveScore;
  final HifzStage currentStage;
  final HifzFsrsState currentFsrs;
  final Color cardBg;
  final Color primaryTextColor;
  final Color secondaryTextColor;
  final ValueChanged<HifzReviewGrade> onSelectGrade;
  final VoidCallback onExitWithoutSaving;

  const TalimFsrsRatingOverlay({
    super.key,
    required this.pageNumber,
    required this.hasObjectiveScore,
    required this.objectiveScore,
    required this.currentStage,
    required this.currentFsrs,
    required this.cardBg,
    required this.primaryTextColor,
    required this.secondaryTextColor,
    required this.onSelectGrade,
    required this.onExitWithoutSaving,
  });

  @override
  Widget build(BuildContext context) {
    final suggested = hasObjectiveScore
        ? HifzReviewGrade.suggestFromAccuracy(objectiveScore)
        : null;
    final previews = HifzFsrsScheduler.previewIntervals(
      currentStage: currentStage,
      currentFsrs: currentFsrs,
    );
    final headerColor = suggested?.color ?? const Color(0xFF0D9488);

    return Container(
      color: Colors.black.withValues(alpha: 0.78),
      alignment: Alignment.center,
      padding: const EdgeInsets.all(20),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 420),
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: headerColor.withValues(alpha: 0.65), width: 1.5),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.32),
              blurRadius: 24,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: headerColor.withValues(alpha: 0.14),
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    currentStage.emoji,
                    style: const TextStyle(fontSize: 22),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Sayfa $pageNumber · Oturum Değerlendirmesi',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: primaryTextColor,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        hasObjectiveScore
                            ? 'Alıştırma Başarısı: %$objectiveScore · Mevcut Aşama: ${currentStage.label}'
                            : 'Ezberden okuyuşunuzu dürüstçe değerlendirin (${currentStage.label})',
                        style: TextStyle(
                          fontSize: 12,
                          color: secondaryTextColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            GridView.count(
              crossAxisCount: 2,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 1.65,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              children: HifzReviewGrade.values.map((grade) {
                final days = previews[grade] ?? 1;
                final isSuggested = suggested == grade;
                return _FsrsGradeTile(
                  grade: grade,
                  intervalDays: days,
                  isSuggested: isSuggested,
                  primaryTextColor: primaryTextColor,
                  secondaryTextColor: secondaryTextColor,
                  onTap: () => onSelectGrade(grade),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: onExitWithoutSaving,
              child: Text(
                'Kaydetmeden Çık',
                style: TextStyle(
                  fontSize: 12.5,
                  color: secondaryTextColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FsrsGradeTile extends StatelessWidget {
  final HifzReviewGrade grade;
  final int intervalDays;
  final bool isSuggested;
  final Color primaryTextColor;
  final Color secondaryTextColor;
  final VoidCallback onTap;

  const _FsrsGradeTile({
    required this.grade,
    required this.intervalDays,
    required this.isSuggested,
    required this.primaryTextColor,
    required this.secondaryTextColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: grade.color.withValues(alpha: isSuggested ? 0.18 : 0.08),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: grade.color.withValues(alpha: isSuggested ? 0.9 : 0.38),
              width: isSuggested ? 1.8 : 1.0,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(grade.emoji, style: const TextStyle(fontSize: 14)),
                  const SizedBox(width: 5),
                  Flexible(
                    child: Text(
                      grade.label,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: primaryTextColor,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 3),
              Text(
                '$intervalDays gün sonra',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: grade.color,
                ),
              ),
              Text(
                isSuggested ? 'Önerilen' : grade.subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 9.5, color: secondaryTextColor),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
