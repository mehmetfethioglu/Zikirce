import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/core_providers.dart';
import '../../../../data/models/puzzle_level.dart';
import '../../../progress/state/progress_controller.dart';
import '../../../runner/domain/runner_economy_controller.dart';
import '../../../session/presentation/screens/session_screen.dart';
import '../../domain/medrese_catalog.dart';
import '../../world_25d/town_twilight_palette.dart';
import '../widgets/medrese_sessions_chrome.dart';
import '../widgets/medrese_valley_board.dart';

/// Interior isometric sessions board inside a Medrese valley with Halil walking
/// past 3-star trees and sitting beneath the next target tree.
class MedreseSessionsScreen extends ConsumerWidget {
  const MedreseSessionsScreen({super.key, required this.packId});

  final String packId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress =
        ref.watch(progressControllerProvider.select((s) => s.progress));
    final controller = ref.read(progressControllerProvider.notifier);
    final levelRepo = ref.watch(levelRepositoryProvider);
    final packs = levelRepo.packs;
    final pack = levelRepo.packById(packId) ??
        (packs.isNotEmpty ? packs.first : null);
    if (pack == null) {
      return const Scaffold(body: Center(child: Text('Medrese bulunamadı')));
    }

    final packIdx = packs.indexWhere((p) => p.id == pack.id);
    final spec = MedreseCatalog.forPack(pack, index: packIdx < 0 ? 0 : packIdx);
    final sessions = MedreseCatalog.buildSessions(
      pack: pack,
      packLevels: levelRepo.levelsInPack(pack.id),
      progress: progress,
    );
    final totalStars = sessions.fold<int>(0, (s, n) => s + n.earnedStars);
    final maxStars = math.max(3, sessions.length * 3);
    final currentNode = sessions.where((n) => n.isCurrent).firstOrNull ??
        (sessions.isNotEmpty ? sessions.first : null);
    final bonusSeconds = ref.watch(
      runnerEconomyControllerProvider.select((s) => s.sessionBonusTimeSeconds),
    );

    return Scaffold(
      backgroundColor: TownTwilightPalette.courtyardMid,
      body: Stack(
        children: [
          Positioned.fill(
            child: MedreseValleyBoard(
              sessions: sessions,
              onTapSession: (node) => _handleTapSession(
                context, ref, pack, node, progress.selectedSessionQuoteCount,
              ),
            ),
          ),
          Positioned(
            top: 0, left: 0,
            child: MedreseDiagonalHeaderBanner(
              spec: spec,
              onBack: () => Navigator.of(context).pop(),
            ),
          ),
          Positioned(
            top: MediaQuery.paddingOf(context).top + 14, right: 14,
            child: MedreseStarCounterPill(earned: totalStars, maxStars: maxStars),
          ),
          if (currentNode != null)
            Positioned(
              left: 14, right: 14,
              bottom: MediaQuery.paddingOf(context).bottom + 12,
              child: MedreseSessionLaunchDock(
                spec: spec,
                currentNode: currentNode,
                quoteCount: progress.selectedSessionQuoteCount,
                runnerBonusSeconds: bonusSeconds,
                onQuoteCountChanged: controller.setSessionQuoteCount,
                onStart: () => _launchSession(
                  context, ref, pack.id, progress.selectedSessionQuoteCount, currentNode,
                ),
              ),
            ),
        ],
      ),
    );
  }

  void _handleTapSession(
    BuildContext context, WidgetRef ref, QuotePack pack, MedreseSessionNodeData node, int quoteCount,
  ) {
    if (!node.unlocked) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Önce ${node.sessionNumber - 1}. oturumu tamamla!'),
          duration: const Duration(seconds: 2),
        ),
      );
      return;
    }
    _launchSession(context, ref, pack.id, quoteCount, node);
  }

  Future<void> _launchSession(
    BuildContext context, WidgetRef ref, String packId, int quoteCount, MedreseSessionNodeData node,
  ) async {
    final bonusSeconds = await ref
        .read(runnerEconomyControllerProvider.notifier)
        .consumeSessionBonusSeconds();
    if (!context.mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SessionScreen(
          packId: packId,
          quoteCount: quoteCount,
          anchorQuoteId: node.anchorQuoteId,
          sessionKey: node.sessionKey,
          runnerBonusSeconds: bonusSeconds,
        ),
      ),
    );
  }
}
