import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../data/models/player_progress.dart';
import '../../../../data/models/puzzle_level.dart';
import '../../../../data/repositories/level_repository.dart';
import 'medrese_building_node.dart';

/// Scrollable vertical S-curve Medrese journey canvas painting paths and nodes.
class MedreseMapCanvas extends StatelessWidget {
  const MedreseMapCanvas({
    super.key,
    required this.packs,
    required this.progress,
    required this.levelRepo,
    required this.onSelectPack,
    required this.onOpenAtelier,
  });

  final List<QuotePack> packs;
  final PlayerProgress progress;
  final LevelRepository levelRepo;
  final void Function(String packId) onSelectPack;
  final VoidCallback onOpenAtelier;

  static const double _rowHeight = 148.0;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final totalHeight = math.max(
          constraints.maxHeight,
          packs.length * _rowHeight + 48.0,
        );
        return SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 16),
          child: SizedBox(
            width: width,
            height: totalHeight,
            child: Stack(
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _VerticalJourneyPathPainter(
                      packs: packs,
                      unlockedIds: progress.unlockedPackIds,
                      availWidth: width,
                      rowHeight: _rowHeight,
                    ),
                  ),
                ),
                for (var i = 0; i < packs.length; i++)
                  _PositionedMapNode(
                    index: i,
                    pack: packs[i],
                    availWidth: width,
                    rowHeight: _rowHeight,
                    progress: progress,
                    levelRepo: levelRepo,
                    onTap: () => progress.unlockedPackIds.contains(packs[i].id)
                        ? onSelectPack(packs[i].id)
                        : onOpenAtelier(),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _PositionedMapNode extends StatelessWidget {
  const _PositionedMapNode({
    required this.index,
    required this.pack,
    required this.availWidth,
    required this.rowHeight,
    required this.progress,
    required this.levelRepo,
    required this.onTap,
  });

  final int index;
  final QuotePack pack;
  final double availWidth;
  final double rowHeight;
  final PlayerProgress progress;
  final LevelRepository levelRepo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final center = _nodeCenterFor(index, availWidth, rowHeight);
    final unlocked = progress.unlockedPackIds.contains(pack.id);
    final selected = progress.selectedPackId == pack.id;
    final lvls = levelRepo.levelsInPack(pack.id);
    final done = lvls.where((l) => progress.completedLevelIds.contains(l.id)).length;

    return Positioned(
      left: (center.dx - 68.0).clamp(8.0, math.max(8.0, availWidth - 144.0)),
      top: center.dy - 46.0,
      child: MedreseBuildingNode(
        pack: pack,
        menzilNumber: index + 1,
        unlocked: unlocked,
        selected: selected,
        doneCount: done,
        totalCount: lvls.length,
        onTap: onTap,
      ),
    );
  }
}

Offset _nodeCenterFor(int index, double availWidth, double rowHeight) {
  const rhythm = [0.27, 0.50, 0.73, 0.50];
  final x = availWidth * rhythm[index % rhythm.length];
  final y = 64.0 + index * rowHeight;
  return Offset(x, y);
}

class _VerticalJourneyPathPainter extends CustomPainter {
  const _VerticalJourneyPathPainter({
    required this.packs,
    required this.unlockedIds,
    required this.availWidth,
    required this.rowHeight,
  });

  final List<QuotePack> packs;
  final Set<String> unlockedIds;
  final double availWidth;
  final double rowHeight;

  @override
  void paint(Canvas canvas, Size size) {
    if (packs.length < 2) return;
    for (var i = 0; i < packs.length - 1; i++) {
      final p1 = _nodeCenterFor(i, availWidth, rowHeight);
      final p2 = _nodeCenterFor(i + 1, availWidth, rowHeight);
      final midY = (p1.dy + p2.dy) / 2;
      final path = Path()
        ..moveTo(p1.dx, p1.dy)
        ..cubicTo(p1.dx, midY, p2.dx, midY, p2.dx, p2.dy);

      final bothUnlocked = unlockedIds.contains(packs[i].id) &&
          unlockedIds.contains(packs[i + 1].id);
      if (bothUnlocked) {
        canvas.drawPath(
          path,
          Paint()
            ..color = const Color(0xFFE7A84E).withValues(alpha: 0.28)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 11
            ..strokeCap = StrokeCap.round,
        );
        canvas.drawPath(
          path,
          Paint()
            ..color = const Color(0xFF3E8E7E)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 4.0
            ..strokeCap = StrokeCap.round,
        );
      } else {
        _drawDashed(canvas, path);
      }
    }
  }

  void _drawDashed(Canvas canvas, Path path) {
    final paint = Paint()
      ..color = const Color(0xFFF6E2B3).withValues(alpha: 0.26)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.8
      ..strokeCap = StrokeCap.round;
    for (final metric in path.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += 14.0) {
        final end = math.min(d + 7.0, metric.length);
        canvas.drawPath(metric.extractPath(d, end), paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _VerticalJourneyPathPainter oldDelegate) {
    return oldDelegate.packs.length != packs.length ||
        oldDelegate.unlockedIds.length != unlockedIds.length ||
        oldDelegate.availWidth != availWidth;
  }
}
