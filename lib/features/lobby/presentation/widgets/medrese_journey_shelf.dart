import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../data/models/player_progress.dart';
import '../../../../data/models/puzzle_level.dart';
import '../../../../data/repositories/level_repository.dart';
import 'medrese_building_node.dart';

/// Winding Medrese journey preview map in the lobby connecting all 23 Risale books.
class MedreseJourneyShelf extends StatelessWidget {
  const MedreseJourneyShelf({
    super.key,
    required this.packs,
    required this.progress,
    required this.levelRepo,
    required this.onSelectPack,
    required this.onOpenAtelier,
    required this.onOpenFullMap,
  });

  final List<QuotePack> packs;
  final PlayerProgress progress;
  final LevelRepository levelRepo;
  final void Function(String packId) onSelectPack;
  final VoidCallback onOpenAtelier;
  final VoidCallback onOpenFullMap;

  static const double _itemStride = 132.0;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final theme = Theme.of(context);
    final unlockedCount =
        packs.where((p) => progress.unlockedPackIds.contains(p.id)).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Menzil Yolculuğu', style: theme.textTheme.titleLarge),
                  const SizedBox(height: 2),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: palette.accentSoft,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '$unlockedCount/${packs.length} Medrese Açık',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: palette.accent,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            TextButton.icon(
              onPressed: onOpenFullMap,
              icon: const Icon(Icons.map_rounded, size: 17),
              label: const Text('Tam Harita'),
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: 8),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        _JourneyMapViewport(
          packs: packs,
          progress: progress,
          levelRepo: levelRepo,
          itemStride: _itemStride,
          onSelectPack: onSelectPack,
          onOpenAtelier: onOpenAtelier,
        ),
      ],
    );
  }
}

class _JourneyMapViewport extends StatelessWidget {
  const _JourneyMapViewport({
    required this.packs,
    required this.progress,
    required this.levelRepo,
    required this.itemStride,
    required this.onSelectPack,
    required this.onOpenAtelier,
  });

  final List<QuotePack> packs;
  final PlayerProgress progress;
  final LevelRepository levelRepo;
  final double itemStride;
  final void Function(String packId) onSelectPack;
  final VoidCallback onOpenAtelier;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      height: 214,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF2F5E6A), Color(0xFF274C56), Color(0xFF183038)],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: palette.inkOutline, width: 1.6),
        boxShadow: [
          BoxShadow(
            color: palette.inkOutline.withValues(alpha: 0.35),
            offset: const Offset(0, 3.5),
            blurRadius: 0,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22.5),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final contentWidth = math.max(
              constraints.maxWidth,
              packs.length * itemStride + 36.0,
            );
            return SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SizedBox(
                width: contentWidth,
                height: 214,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: CustomPaint(
                        painter: _HorizontalPathPainter(
                          packs: packs,
                          unlockedIds: progress.unlockedPackIds,
                          itemStride: itemStride,
                        ),
                      ),
                    ),
                    for (var i = 0; i < packs.length; i++)
                      _PositionedShelfNode(
                        index: i,
                        pack: packs[i],
                        itemStride: itemStride,
                        progress: progress,
                        levelRepo: levelRepo,
                        onSelectPack: onSelectPack,
                        onOpenAtelier: onOpenAtelier,
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _PositionedShelfNode extends StatelessWidget {
  const _PositionedShelfNode({
    required this.index,
    required this.pack,
    required this.itemStride,
    required this.progress,
    required this.levelRepo,
    required this.onSelectPack,
    required this.onOpenAtelier,
  });

  final int index;
  final QuotePack pack;
  final double itemStride;
  final PlayerProgress progress;
  final LevelRepository levelRepo;
  final void Function(String packId) onSelectPack;
  final VoidCallback onOpenAtelier;

  @override
  Widget build(BuildContext context) {
    final unlocked = progress.unlockedPackIds.contains(pack.id);
    final selected = progress.selectedPackId == pack.id;
    final lvls = levelRepo.levelsInPack(pack.id);
    final done =
        lvls.where((l) => progress.completedLevelIds.contains(l.id)).length;

    return Positioned(
      left: 18.0 + index * itemStride,
      top: index.isEven ? 16.0 : 40.0,
      child: MedreseBuildingNode(
        pack: pack,
        menzilNumber: index + 1,
        unlocked: unlocked,
        selected: selected,
        doneCount: done,
        totalCount: lvls.length,
        compact: true,
        onTap: unlocked ? () => onSelectPack(pack.id) : onOpenAtelier,
      ),
    );
  }
}

class _HorizontalPathPainter extends CustomPainter {
  const _HorizontalPathPainter({
    required this.packs,
    required this.unlockedIds,
    required this.itemStride,
  });

  final List<QuotePack> packs;
  final Set<String> unlockedIds;
  final double itemStride;

  @override
  void paint(Canvas canvas, Size size) {
    final starPaint =
        Paint()..color = const Color(0xFFF6E2B3).withValues(alpha: 0.22);
    for (var x = 28.0; x < size.width; x += 96.0) {
      canvas.drawCircle(Offset(x, 18), 1.5, starPaint);
      canvas.drawCircle(Offset(x + 42, 186), 1.8, starPaint);
    }

    if (packs.length < 2) return;

    for (var i = 0; i < packs.length - 1; i++) {
      final p1 = _anchorFor(i);
      final p2 = _anchorFor(i + 1);
      final midX = (p1.dx + p2.dx) / 2;
      final path = Path()
        ..moveTo(p1.dx, p1.dy)
        ..cubicTo(midX, p1.dy, midX, p2.dy, p2.dx, p2.dy);

      final bothUnlocked = unlockedIds.contains(packs[i].id) &&
          unlockedIds.contains(packs[i + 1].id);
      if (bothUnlocked) {
        canvas.drawPath(
          path,
          Paint()
            ..color = const Color(0xFFE7A84E).withValues(alpha: 0.30)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 9
            ..strokeCap = StrokeCap.round,
        );
        canvas.drawPath(
          path,
          Paint()
            ..color = const Color(0xFF3E8E7E)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3.6
            ..strokeCap = StrokeCap.round,
        );
      } else {
        _drawDashedCurve(canvas, path);
      }
    }
  }

  Offset _anchorFor(int index) {
    final x = 18.0 + index * itemStride + 57.0;
    final y = (index.isEven ? 16.0 : 40.0) + 46.0;
    return Offset(x, y);
  }

  void _drawDashedCurve(Canvas canvas, Path path) {
    final paint = Paint()
      ..color = const Color(0xFFF6E2B3).withValues(alpha: 0.26)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;
    for (final metric in path.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += 12.0) {
        final end = math.min(d + 6.0, metric.length);
        canvas.drawPath(metric.extractPath(d, end), paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _HorizontalPathPainter oldDelegate) {
    return oldDelegate.packs.length != packs.length ||
        oldDelegate.unlockedIds.length != unlockedIds.length;
  }
}
