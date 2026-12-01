import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/services/haptic_service.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../../irfan/presentation/widgets/irfan_seljuk_star_painter.dart';
import '../../providers/prayer_providers.dart';
import 'prayer_circular_ring.dart';

class PrayerKazaSummaryRow extends StatelessWidget {
  final KazaSummary summary;
  final VoidCallback onOpenKazaManager;

  const PrayerKazaSummaryRow({
    super.key,
    required this.summary,
    required this.onOpenKazaManager,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Row(
      children: [
        Expanded(
          child: _KazaSummaryTile(
            topContent: Text(
              '${summary.totalCompleted}',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: context.colors.primaryText,
              ),
            ),
            label: l10n.namazCompleted,
            progress: summary.weeklyMeltedPercent,
            progressColor: const Color(0xFF2E7D32),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _KazaSummaryTile(
            topContent: Text(
              '${summary.totalRemaining}',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: context.colors.primaryText,
              ),
            ),
            label: l10n.namazRemaining,
            progress: summary.generalMeltedPercent,
            progressColor: const Color(0xFF1A237E),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: InkWell(
            onTap: onOpenKazaManager,
            borderRadius: BorderRadius.circular(20),
            child: _KazaSummaryTile(
              topContent: Icon(
                Icons.settings_rounded,
                size: 22,
                color: context.colors.primaryText,
              ),
              label: l10n.namazManageMissed,
              progress: 1.0,
              progressColor: const Color(0xFFD4A574),
            ),
          ),
        ),
      ],
    );
  }
}

class _KazaSummaryTile extends StatelessWidget {
  final Widget topContent;
  final String label;
  final double progress;
  final Color progressColor;

  const _KazaSummaryTile({
    required this.topContent,
    required this.label,
    required this.progress,
    required this.progressColor,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            offset: const Offset(0, 2),
            blurRadius: 8,
          ),
        ],
      ),
      child: Column(
        children: [
          topContent,
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(fontSize: 11, color: colors.secondaryTextAlt),
          ),
          const SizedBox(height: 10),
          PrayerCircularRing(
            progress: progress,
            size: 46,
            strokeWidth: 3.5,
            progressColor: progressColor,
            trackColor: colors.borderStroke.withValues(alpha: 0.5),
          ),
        ],
      ),
    );
  }
}

class PrayerIrfanLibraryShortcutCard extends StatelessWidget {
  const PrayerIrfanLibraryShortcutCard({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;
    final isTr = l10n.isTurkish;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          HapticService.selectionClick();
          context.go('/irfan?tab=library');
        },
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                colors.cardBackground,
                colors.accent.withValues(alpha: 0.08),
              ],
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: colors.accent.withValues(alpha: 0.28),
              width: 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: colors.accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                alignment: Alignment.center,
                child: IrfanSeljukStarBadge(
                  size: 30,
                  color: colors.accent,
                  accentColor: const Color(0xFFD4A574),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: _LibraryShortcutCopy(
                  title: isTr
                      ? '32 Farz İlmihal & İrfan Meydanı'
                      : '32 Farz Catechism & Wisdom Plaza',
                  subtitle: l10n.irfanShortcutSubtitle,
                ),
              ),
              const SizedBox(width: 10),
              _LibraryShortcutOpenPill(isTr: isTr),
            ],
          ),
        ),
      ),
    );
  }
}

class _LibraryShortcutCopy extends StatelessWidget {
  final String title;
  final String subtitle;

  const _LibraryShortcutCopy({required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.bold,
            color: colors.primaryText,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          subtitle,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 12,
            height: 1.35,
            color: colors.secondaryTextAlt,
          ),
        ),
      ],
    );
  }
}

class _LibraryShortcutOpenPill extends StatelessWidget {
  final bool isTr;

  const _LibraryShortcutOpenPill({required this.isTr});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: context.colors.accent,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            isTr ? 'Aç' : 'Open',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(width: 3),
          const Icon(
            Icons.arrow_forward_ios_rounded,
            size: 11,
            color: Colors.white,
          ),
        ],
      ),
    );
  }
}
