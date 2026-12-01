import 'package:flutter/material.dart';
import '../../../../core/services/haptic_service.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../domain/models/religious_calendar_models.dart';
import '../../services/ramadan_imsakiye_service.dart';

/// Ramazan canlı iftar/sahur geri sayımı ve İmsak/İftar şeridi kartı.
class RamadanLiveCountdownCard extends StatelessWidget {
  final RamadanStatus status;
  final RamadanCountdownInfo? countdown;
  final bool isTr;
  final AppThemeColors colors;
  final VoidCallback onOpenImsakiye;

  const RamadanLiveCountdownCard({
    super.key,
    required this.status,
    required this.countdown,
    required this.isTr,
    required this.colors,
    required this.onOpenImsakiye,
  });

  @override
  Widget build(BuildContext context) {
    const emerald = Color(0xFF10B981);
    final isIftar = countdown?.isIftarTarget ?? true;
    final title = status.isActive
        ? (isIftar
            ? (isTr ? 'İftara Kalan Süre' : 'Time Until Iftar')
            : (isTr ? 'Sahura / İmsaka Kalan' : 'Time Until Suhoor'))
        : (isTr
            ? 'Ramazan\'a ${status.daysUntilStart} Gün Kaldı'
            : '${status.daysUntilStart} Days Until Ramadan');

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: emerald.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: emerald.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _LiveCountdownHeader(
            title: title,
            formattedRemaining: countdown?.formattedRemaining ?? '--:--:--',
            isTr: isTr,
            colors: colors,
            onOpenImsakiye: onOpenImsakiye,
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(5),
            child: LinearProgressIndicator(
              value: countdown?.progress ?? 0.0,
              minHeight: 5,
              backgroundColor: colors.borderStroke.withValues(alpha: 0.4),
              valueColor: const AlwaysStoppedAnimation<Color>(emerald),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${isTr ? "İmsak" : "Suhoor"}: ${countdown?.imsakTime ?? "--:--"}',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: colors.primaryText,
                ),
              ),
              Text(
                '${isTr ? "İftar" : "Iftar"}: ${countdown?.iftarTime ?? "--:--"}',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: colors.primaryText,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LiveCountdownHeader extends StatelessWidget {
  final String title;
  final String formattedRemaining;
  final bool isTr;
  final AppThemeColors colors;
  final VoidCallback onOpenImsakiye;

  const _LiveCountdownHeader({
    required this.title,
    required this.formattedRemaining,
    required this.isTr,
    required this.colors,
    required this.onOpenImsakiye,
  });

  @override
  Widget build(BuildContext context) {
    const emerald = Color(0xFF10B981);
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: emerald,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                formattedRemaining,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  fontFeatures: const [FontFeature.tabularFigures()],
                  color: colors.primaryText,
                ),
              ),
            ],
          ),
        ),
        FilledButton.icon(
          onPressed: () {
            HapticService.selectionClick();
            onOpenImsakiye();
          },
          icon: const Icon(Icons.calendar_month_rounded, size: 15),
          label: Text(isTr ? '30 Günlük İmsakiye' : 'Timetable'),
          style: FilledButton.styleFrom(
            backgroundColor: emerald,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            textStyle:
                const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }
}
