import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/core_providers.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/utils/turkish_text.dart';
import '../../../../core/widgets/modern_popup_dialog.dart';
import '../../../../data/models/league_models.dart';
import '../../domain/leaderboard_engine.dart';

/// Haftalık 20 kişilik Divan Ligi grubunu yükselme/düşme çizgileriyle gösterir.
Future<void> showWeeklyCohortSheet(BuildContext context) {
  return showModernPopup<void>(
    context: context,
    builder: (_) => const WeeklyCohortSheet(),
  );
}

class WeeklyCohortSheet extends ConsumerWidget {
  const WeeklyCohortSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.palette;
    final todayKey = TurkishText.dateKey(DateTime.now());
    final asyncCohort = ref.watch(weeklyLeagueProvider(todayKey));
    final remaining = LeaderboardEngine.formatRemaining(
      LeaderboardEngine.timeUntilWeekEnd(DateTime.now()),
    );

    return Container(
      constraints: const BoxConstraints(maxHeight: 540),
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
      decoration: BoxDecoration(
        color: palette.canvas,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: palette.inkOutline, width: 1.5),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.groups_rounded, color: palette.accent, size: 22),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Haftalık 20\'li Lig Grubu',
                  style: TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w900,
                    color: palette.ink,
                  ),
                ),
              ),
              IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: Icon(Icons.close_rounded, color: palette.inkMuted),
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
          Text(
            'Hafta bitimine: $remaining',
            style: TextStyle(fontSize: 12, color: palette.inkMuted),
          ),
          const SizedBox(height: 12),
          Flexible(
            child: asyncCohort.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, _) => _CohortEmptyBox(palette: palette),
              data: (summary) {
                if (summary == null) {
                  return _CohortEmptyBox(palette: palette);
                }
                return _CohortListBody(summary: summary);
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _CohortEmptyBox extends StatelessWidget {
  const _CohortEmptyBox({required this.palette});

  final AppPalette palette;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: palette.border),
      ),
      child: Text(
        'Bu haftaki 20 kişilik gruba katılmak için bir Medrese oturumu, Günün Vecizesi veya 27 Soru tamamla!',
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 13.5, color: palette.inkMuted),
      ),
    );
  }
}

class _CohortListBody extends StatelessWidget {
  const _CohortListBody({required this.summary});

  final WeeklyLeagueSummary summary;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final entries = summary.entries;
    if (entries.isEmpty) {
      return _CohortEmptyBox(palette: palette);
    }

    final demotionStartRank = summary.demotionCount > 0
        ? entries.length - summary.demotionCount + 1
        : 999;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (summary.lastWeekResult != null) ...[
          _LastWeekResultBanner(
            result: summary.lastWeekResult!,
            palette: palette,
          ),
          const SizedBox(height: 8),
        ],
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: palette.accentSoft,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              Text(
                '${summary.tierName} • Grup #${summary.cohortId}',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: palette.accent,
                ),
              ),
              const Spacer(),
              Text(
                '${summary.cohortSize} / ${summary.maxCohortSize} Oyuncu',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: palette.inkMuted,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Flexible(
          child: ListView(
            shrinkWrap: true,
            children: [
              for (final m in entries) ...[
                if (m.rank == 1 && summary.promotionCount > 0)
                  _ZoneBanner(
                    label: '▲ Yükselme Hattı (İlk ${summary.promotionCount})',
                    color: palette.accent,
                  ),
                if (m.rank == demotionStartRank)
                  _ZoneBanner(
                    label: '▼ Düşme Hattı',
                    color: palette.coral,
                  ),
                _MemberRow(member: m),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _LastWeekResultBanner extends StatelessWidget {
  const _LastWeekResultBanner({
    required this.result,
    required this.palette,
  });

  final WeeklyLeagueLastResult result;
  final AppPalette palette;

  @override
  Widget build(BuildContext context) {
    final (msg, color) = switch (result.outcome) {
      'promoted' => (
          'Geçen hafta #${result.rank} oldun ve bir üst lige yükseldin!',
          palette.accent,
        ),
      'demoted' => (
          'Geçen hafta #${result.rank} oldun; bu hafta yeniden yüksel!',
          palette.coral,
        ),
      _ => (
          'Geçen hafta #${result.rank} olarak ligdeki yerini korudun.',
          palette.warm,
        ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Text(
        msg,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w800,
          color: color,
        ),
      ),
    );
  }
}

class _ZoneBanner extends StatelessWidget {
  const _ZoneBanner({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w900,
          color: color,
        ),
      ),
    );
  }
}

class _MemberRow extends StatelessWidget {
  const _MemberRow({required this.member});

  final WeeklyLeagueMember member;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final zoneColor = switch (member.zone) {
      LeagueCohortZone.promotion => palette.accent,
      LeagueCohortZone.demotion => palette.coral,
      LeagueCohortZone.safe => palette.inkMuted,
    };
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: member.isCurrentPlayer ? palette.warmSoft : palette.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: member.isCurrentPlayer ? palette.warm : palette.border,
          width: member.isCurrentPlayer ? 1.5 : 1,
        ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 28,
            child: Text(
              '#${member.rank}',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w900,
                color: zoneColor,
              ),
            ),
          ),
          Expanded(
            child: Text(
              member.nickname,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight:
                    member.isCurrentPlayer ? FontWeight.w900 : FontWeight.w700,
                color: palette.ink,
              ),
            ),
          ),
          Text(
            '${member.weeklyScore} P',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w900,
              color: zoneColor,
            ),
          ),
        ],
      ),
    );
  }
}
