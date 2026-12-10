import 'package:flutter/material.dart';
import '../../domain/hifz_curriculum_planner.dart';
import '../../domain/hifz_fsrs_models.dart';

class HifzMethodOptionTile extends StatelessWidget {
  final HifzCurriculumMethod method;
  final bool isSelected;
  final Color surfaceBg;
  final Color borderStroke;
  final Color accent;
  final Color primaryText;
  final Color secondaryText;
  final VoidCallback onTap;

  const HifzMethodOptionTile({
    super.key,
    required this.method,
    required this.isSelected,
    required this.surfaceBg,
    required this.borderStroke,
    required this.accent,
    required this.primaryText,
    required this.secondaryText,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? accent.withValues(alpha: 0.12) : surfaceBg,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isSelected ? accent : borderStroke,
              width: isSelected ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              Icon(
                isSelected
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_off_rounded,
                color: isSelected ? accent : secondaryText,
                size: 20,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      method.title,
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: primaryText),
                    ),
                    Text(
                      method.description,
                      style: TextStyle(fontSize: 11, color: secondaryText),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class HifzAnchorPagePickerRow extends StatelessWidget {
  final int anchorPage;
  final Color surfaceBg;
  final Color accent;
  final Color primaryText;
  final ValueChanged<int> onChanged;

  const HifzAnchorPagePickerRow({
    super.key,
    required this.anchorPage,
    required this.surfaceBg,
    required this.accent,
    required this.primaryText,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 4),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(color: surfaceBg, borderRadius: BorderRadius.circular(12)),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'Başlangıç Sayfası',
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: primaryText),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.remove_circle_outline, size: 20),
            onPressed: anchorPage > 1 ? () => onChanged(anchorPage - 1) : null,
          ),
          Text('$anchorPage', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: accent)),
          IconButton(
            icon: const Icon(Icons.add_circle_outline, size: 20),
            onPressed: anchorPage < 604 ? () => onChanged(anchorPage + 1) : null,
          ),
        ],
      ),
    );
  }
}

class HifzProjectionPreviewCard extends StatelessWidget {
  final HifzCurriculumProjection projection;
  final Color accent;
  final Color primaryText;
  final Color secondaryText;

  const HifzProjectionPreviewCard({
    super.key,
    required this.projection,
    required this.accent,
    required this.primaryText,
    required this.secondaryText,
  });

  @override
  Widget build(BuildContext context) {
    final dateStr = HifzCurriculumPlanner.formatTurkishDate(projection.projectedCompletionDate);
    return Container(
      key: const Key('hifz_wizard_projection_card'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: accent.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('📅 Tahmini Hedef Takvimi', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: accent)),
          const SizedBox(height: 6),
          Text(
            projection.remainingPages == 0
                ? 'Tüm hedef sayfalar Pişmiş/Has seviyesinde tamamlanmış!'
                : '${projection.remainingPages} kalan sayfa · ${projection.estimatedCalendarDays} gün (~${projection.estimatedDailyMinutes} dk/gün)',
            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: primaryText),
          ),
          const SizedBox(height: 3),
          Text(
            'Tahmini Bitiş: $dateStr (${projection.completedPages}/${projection.totalTargetPages} sayfa hazır)',
            style: TextStyle(fontSize: 11.5, color: secondaryText),
          ),
        ],
      ),
    );
  }
}
