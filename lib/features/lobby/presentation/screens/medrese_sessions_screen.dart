import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/core_providers.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../data/models/puzzle_level.dart';
import '../../../progress/state/progress_controller.dart';
import '../../../session/presentation/screens/session_screen.dart';
import '../../domain/medrese_catalog.dart';
import '../widgets/medrese_sessions_chrome.dart';
import '../widgets/session_board_backdrop_painter.dart';
import '../widgets/session_isometric_tile.dart';

/// Interior isometric sessions board inside a Medrese (Reference Image 2 style).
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
    final palette = context.palette;

    return Scaffold(
      backgroundColor: palette.canvas,
      body: Stack(
        children: [
          Positioned.fill(
            child: _IsometricSessionsBoard(
              sessions: sessions,
              onTapSession: (node) => _handleTapSession(
                context,
                pack,
                node,
                progress.selectedSessionQuoteCount,
              ),
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            child: MedreseDiagonalHeaderBanner(
              spec: spec,
              onBack: () => Navigator.of(context).pop(),
            ),
          ),
          Positioned(
            top: MediaQuery.paddingOf(context).top + 14,
            right: 14,
            child: MedreseStarCounterPill(
              earned: totalStars,
              maxStars: maxStars,
            ),
          ),
          if (currentNode != null)
            Positioned(
              left: 14,
              right: 14,
              bottom: MediaQuery.paddingOf(context).bottom + 12,
              child: MedreseSessionLaunchDock(
                spec: spec,
                currentNode: currentNode,
                quoteCount: progress.selectedSessionQuoteCount,
                onQuoteCountChanged: controller.setSessionQuoteCount,
                onStart: () => _launchSession(
                  context,
                  pack.id,
                  progress.selectedSessionQuoteCount,
                  currentNode,
                ),
              ),
            ),
        ],
      ),
    );
  }

  void _handleTapSession(
    BuildContext context,
    QuotePack pack,
    MedreseSessionNodeData node,
    int quoteCount,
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
    _launchSession(context, pack.id, quoteCount, node);
  }

  void _launchSession(
    BuildContext context,
    String packId,
    int quoteCount,
    MedreseSessionNodeData node,
  ) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SessionScreen(
          packId: packId,
          quoteCount: quoteCount,
          anchorQuoteId: node.anchorQuoteId,
          sessionKey: node.sessionKey,
        ),
      ),
    );
  }
}

class _IsometricSessionsBoard extends StatelessWidget {
  const _IsometricSessionsBoard({
    required this.sessions,
    required this.onTapSession,
  });

  final List<MedreseSessionNodeData> sessions;
  final void Function(MedreseSessionNodeData node) onTapSession;

  static const double _stepY = 104.0;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final topPad = MediaQuery.paddingOf(context).top + 124.0;
        final botPad = MediaQuery.paddingOf(context).bottom + 148.0;
        final contentH = math.max(
          constraints.maxHeight,
          topPad + botPad + (sessions.length + 1) * _stepY,
        );

        var lastUnlockedIdx = 0;
        for (var i = 0; i < sessions.length; i++) {
          if (sessions[i].unlocked) lastUnlockedIdx = i;
        }
        final cutoffY = _centerFor(lastUnlockedIdx, w, contentH, botPad).dy - 48;

        return SingleChildScrollView(
          reverse: true,
          child: SizedBox(
            width: w,
            height: contentH,
            child: Stack(
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: SessionBoardBackdropPainter(
                      palette: palette,
                      isDark: isDark,
                      unlockedCutoffY: cutoffY,
                    ),
                  ),
                ),
                Positioned(
                  left: (w * 0.66 - 39).clamp(16.0, w - 94.0),
                  top: math.max(
                    topPad - 40,
                    _centerFor(sessions.length, w, contentH, botPad).dy - 38,
                  ),
                  child: const IsometricFinishFlagTile(),
                ),
                for (var i = 0; i < sessions.length; i++)
                  _positionedTile(i, w, contentH, botPad),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _positionedTile(int i, double w, double contentH, double botPad) {
    final c = _centerFor(i, w, contentH, botPad);
    return Positioned(
      left: (c.dx - 59).clamp(6.0, w - 124.0),
      top: c.dy - 56,
      child: SessionIsometricTile(
        node: sessions[i],
        onTap: () => onTapSession(sessions[i]),
      ),
    );
  }

  Offset _centerFor(int idx, double w, double contentH, double botPad) {
    const xRhythm = [0.46, 0.64, 0.44, 0.28, 0.48, 0.70];
    final x = w * xRhythm[idx % xRhythm.length];
    final y = contentH - botPad - 58 - idx * _stepY;
    return Offset(x, y);
  }
}
