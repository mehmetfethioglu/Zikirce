import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/core_providers.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/tactile_game_button.dart';
import '../../../../data/models/puzzle_level.dart';
import '../../../atelier/presentation/screens/atelier_screen.dart';
import '../../../progress/state/progress_controller.dart';
import '../../../progress/state/retention_engine.dart';
import '../../domain/medrese_catalog.dart';
import '../widgets/medrese_map_canvas.dart';
import 'medrese_sessions_screen.dart';

/// Full-screen vertical S-curve journey map showcasing all 23 Risale books
/// as domed Medrese milestones along an illuminated path.
class MedreseJourneyMapScreen extends ConsumerWidget {
  const MedreseJourneyMapScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress =
        ref.watch(progressControllerProvider.select((s) => s.progress));
    final controller = ref.read(progressControllerProvider.notifier);
    final levelRepo = ref.watch(levelRepositoryProvider);
    final packs = levelRepo.packs;
    final unlockedCount =
        packs.where((p) => progress.unlockedPackIds.contains(p.id)).length;
    final selectedPack = levelRepo.packById(progress.selectedPackId) ??
        (packs.isNotEmpty ? packs.first : null);
    final selectedLevels = selectedPack == null
        ? const <PuzzleLevel>[]
        : levelRepo.levelsInPack(selectedPack.id);
    final selectedDone = selectedLevels
        .where((l) => progress.completedLevelIds.contains(l.id))
        .length;
    final weeklyPack =
        RetentionEngine.weeklyFeaturedPack(packs, DateTime.now());

    final palette = context.palette;
    final selectedSpec = selectedPack == null
        ? null
        : MedreseCatalog.forPack(
            selectedPack,
            index: packs.indexOf(selectedPack),
          );

    return Scaffold(
      backgroundColor: palette.canvas,
      body: SafeArea(
        child: Column(
          children: [
            _MapTopBar(
              unlockedCount: unlockedCount,
              totalCount: packs.length,
              coins: progress.coins,
              onBack: () => Navigator.of(context).pop(),
              onOpenAtelier: () => _openAtelier(context),
            ),
            if (weeklyPack != null)
              _WeeklyExpeditionBanner(
                spec: MedreseCatalog.forPack(
                  weeklyPack,
                  index: packs.indexOf(weeklyPack),
                ),
                unlocked: progress.unlockedPackIds.contains(weeklyPack.id),
                onTap: () => progress.unlockedPackIds.contains(weeklyPack.id)
                    ? controller.selectPack(weeklyPack.id)
                    : _openAtelier(context),
              ),
            Expanded(
              child: MedreseMapCanvas(
                packs: packs,
                progress: progress,
                levelRepo: levelRepo,
                onSelectPack: controller.selectPack,
                onOpenAtelier: () => _openAtelier(context),
              ),
            ),
            if (selectedPack != null && selectedSpec != null)
              _SelectedMedreseFooter(
                spec: selectedSpec,
                doneCount: selectedDone,
                totalCount: selectedLevels.length,
                onEnterMedrese: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        MedreseSessionsScreen(packId: selectedPack.id),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _openAtelier(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const AtelierScreen()),
    );
  }
}

class _MapTopBar extends StatelessWidget {
  const _MapTopBar({
    required this.unlockedCount,
    required this.totalCount,
    required this.coins,
    required this.onBack,
    required this.onOpenAtelier,
  });

  final int unlockedCount;
  final int totalCount;
  final int coins;
  final VoidCallback onBack;
  final VoidCallback onOpenAtelier;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      child: Row(
        children: [
          IconButton(
            onPressed: onBack,
            tooltip: 'Haritadan çık',
            icon: Icon(Icons.arrow_back_rounded, color: palette.ink),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Menzil Yolculuğu',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    color: palette.ink,
                  ),
                ),
                Text(
                  '$unlockedCount / $totalCount Medrese Açık',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: palette.accent,
                  ),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: onOpenAtelier,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
              decoration: BoxDecoration(
                color: palette.surface,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: palette.warm, width: 1.4),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.toll_rounded, size: 16, color: palette.warm),
                  const SizedBox(width: 5),
                  Text(
                    '$coins',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                      color: palette.ink,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SelectedMedreseFooter extends StatelessWidget {
  const _SelectedMedreseFooter({
    required this.spec,
    required this.doneCount,
    required this.totalCount,
    required this.onEnterMedrese,
  });

  final MedreseSpec spec;
  final int doneCount;
  final int totalCount;
  final VoidCallback onEnterMedrese;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final ratio =
        totalCount <= 0 ? 0.0 : (doneCount / totalCount).clamp(0.0, 1.0);
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
        border: Border(top: BorderSide(color: palette.border, width: 1.4)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      spec.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w900,
                        color: palette.ink,
                      ),
                    ),
                    Text(
                      '${spec.city} • ${spec.yearLabel} • ${spec.eraLabel}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: palette.inkMuted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '$doneCount / $totalCount vecize',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: palette.warm,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 6,
              backgroundColor: palette.surfaceMuted,
              valueColor: AlwaysStoppedAnimation<Color>(palette.accent),
            ),
          ),
          const SizedBox(height: 10),
          TactileGameButton(
            expanded: true,
            compact: true,
            color: palette.accent,
            icon: Icons.meeting_room_rounded,
            label: 'Medreseye Gir',
            onPressed: onEnterMedrese,
          ),
        ],
      ),
    );
  }
}

class _WeeklyExpeditionBanner extends StatelessWidget {
  const _WeeklyExpeditionBanner({
    required this.spec,
    required this.unlocked,
    required this.onTap,
  });

  final MedreseSpec spec;
  final bool unlocked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 6),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: palette.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: palette.warm.withValues(alpha: 0.65)),
          ),
          child: Row(
            children: [
              Icon(Icons.explore_rounded, size: 16, color: palette.warm),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Haftanın Seferi: ${spec.name}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: palette.ink,
                  ),
                ),
              ),
              Text(
                unlocked ? 'Seç →' : 'Aç',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w900,
                  color: palette.accent,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
