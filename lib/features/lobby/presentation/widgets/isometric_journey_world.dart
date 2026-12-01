import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../data/models/player_progress.dart';
import '../../../../data/models/puzzle_level.dart';
import '../../domain/medrese_catalog.dart';
import 'isometric_step_path.dart';
import 'talebe_walker_widget.dart';

/// Full-bleed 3D isometric Medrese journey world (Reference Image 1 style)
/// with extruded stepping stones and Mario-pipe-style doorway entry.
class IsometricJourneyWorld extends StatefulWidget {
  const IsometricJourneyWorld({
    super.key,
    required this.packs,
    required this.progress,
    required this.nickname,
    required this.onSelectPack,
    required this.onEnterMedrese,
    required this.onLockedMedreseTap,
  });

  final List<QuotePack> packs;
  final PlayerProgress progress;
  final String nickname;
  final Future<void> Function(String packId) onSelectPack;
  final Future<void> Function(QuotePack pack) onEnterMedrese;
  final void Function(QuotePack pack, MedreseSpec spec) onLockedMedreseTap;

  @override
  State<IsometricJourneyWorld> createState() => _IsometricJourneyWorldState();
}

class _IsometricJourneyWorldState extends State<IsometricJourneyWorld>
    with SingleTickerProviderStateMixin {
  static const double _rowStride = 166.0;

  late final AnimationController _entryController;
  bool _isEntering = false;
  List<Offset> _walkWaypoints = const [];
  int? _enteringTargetIdx;

  @override
  void initState() {
    super.initState();
    _entryController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 780),
    );
  }

  @override
  void dispose() {
    _entryController.dispose();
    super.dispose();
  }

  Offset _nodeCenter(int idx, double w, double contentH, double botPad) {
    const xRhythm = [0.46, 0.70, 0.50, 0.28];
    final x = w * xRhythm[idx % xRhythm.length];
    final y = contentH - botPad - 82.0 - idx * _rowStride;
    return Offset(x, y);
  }

  Offset _doorThresholdFor(Offset nodeCenter) =>
      nodeCenter + const Offset(-16, 12);

  Future<void> _handleUnlockedTap(
    int targetIdx,
    double w,
    double contentH,
    double botPad,
  ) async {
    if (_isEntering) return;
    final pack = widget.packs[targetIdx];
    final currentIdx = math.max(
      0,
      widget.packs.indexWhere((p) => p.id == widget.progress.selectedPackId),
    );

    final points = <Offset>[];
    final step = currentIdx <= targetIdx ? 1 : -1;
    final dist = (targetIdx - currentIdx).abs();
    if (dist == 0) {
      final threshold = _doorThresholdFor(_nodeCenter(targetIdx, w, contentH, botPad));
      points.add(threshold + const Offset(-14, 24));
      points.add(threshold);
    } else {
      final hops = math.min(dist, 3);
      for (var k = 0; k <= hops; k++) {
        final idx = (currentIdx + (step * dist * (k / hops))).round();
        points.add(_doorThresholdFor(_nodeCenter(idx, w, contentH, botPad)));
      }
    }

    setState(() {
      _isEntering = true;
      _walkWaypoints = points;
      _enteringTargetIdx = targetIdx;
    });

    await widget.onSelectPack(pack.id);
    _entryController.reset();
    await _entryController.forward();
    if (!mounted) return;

    await widget.onEnterMedrese(pack);
    if (!mounted) return;
    setState(() {
      _isEntering = false;
      _walkWaypoints = const [];
      _enteringTargetIdx = null;
    });
    _entryController.reset();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final packs = widget.packs;

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: isDark
              ? [const Color(0xFF14282E), palette.canvas, const Color(0xFF1A3A3D)]
              : [palette.surface, palette.canvas, palette.accentSoft],
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final w = constraints.maxWidth;
          final topPad = MediaQuery.paddingOf(context).top + 126.0;
          final botPad = MediaQuery.paddingOf(context).bottom + 76.0;
          final contentH = math.max(
            constraints.maxHeight,
            topPad + botPad + packs.length * _rowStride,
          );
          final selectedIdx = math.max(
            0,
            packs.indexWhere((p) => p.id == widget.progress.selectedPackId),
          );
          final firstLockedIdx = packs.indexWhere(
            (p) => !widget.progress.unlockedPackIds.contains(p.id),
          );

          return SingleChildScrollView(
            reverse: true,
            child: SizedBox(
              width: w,
              height: contentH,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: IsometricStepPathPainter(
                        packs: packs,
                        unlockedIds: widget.progress.unlockedPackIds,
                        palette: palette,
                        centerOf: (i) => _nodeCenter(i, w, contentH, botPad),
                      ),
                    ),
                  ),
                  for (var i = 0; i < packs.length; i++)
                    _PositionedMedreseSlot(
                      center: _nodeCenter(i, w, contentH, botPad),
                      availWidth: w,
                      pack: packs[i],
                      spec: MedreseCatalog.forPack(packs[i], index: i),
                      unlocked: widget.progress.unlockedPackIds.contains(packs[i].id),
                      selected: widget.progress.selectedPackId == packs[i].id,
                      showActiveCallout: i == selectedIdx && !_isEntering,
                      showUnlockCallout: i == firstLockedIdx,
                      onTap: () => widget.progress.unlockedPackIds.contains(packs[i].id)
                          ? _handleUnlockedTap(i, w, contentH, botPad)
                          : widget.onLockedMedreseTap(
                              packs[i],
                              MedreseCatalog.forPack(packs[i], index: i),
                            ),
                    ),
                  _AnimatedWalkerSlot(
                    controller: _entryController,
                    isEntering: _isEntering,
                    walkWaypoints: _walkWaypoints,
                    idlePos: _doorThresholdFor(
                          _nodeCenter(selectedIdx, w, contentH, botPad),
                        ) +
                        const Offset(-16, 20),
                    targetPos: _doorThresholdFor(
                      _nodeCenter(_enteringTargetIdx ?? selectedIdx, w, contentH, botPad),
                    ),
                    availWidth: w,
                    nickname: widget.nickname,
                    progress: widget.progress,
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _PositionedMedreseSlot extends StatelessWidget {
  const _PositionedMedreseSlot({
    required this.center,
    required this.availWidth,
    required this.pack,
    required this.spec,
    required this.unlocked,
    required this.selected,
    required this.showActiveCallout,
    required this.showUnlockCallout,
    required this.onTap,
  });

  final Offset center;
  final double availWidth;
  final QuotePack pack;
  final MedreseSpec spec;
  final bool unlocked;
  final bool selected;
  final bool showActiveCallout;
  final bool showUnlockCallout;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: (center.dx - 78).clamp(6.0, availWidth - 162.0),
      top: center.dy - 98,
      child: IsometricMedreseNodeTile(
        pack: pack,
        spec: spec,
        unlocked: unlocked,
        selected: selected,
        showActiveCallout: showActiveCallout,
        showUnlockCallout: showUnlockCallout,
        onTap: onTap,
      ),
    );
  }
}

class _AnimatedWalkerSlot extends StatelessWidget {
  const _AnimatedWalkerSlot({
    required this.controller,
    required this.isEntering,
    required this.walkWaypoints,
    required this.idlePos,
    required this.targetPos,
    required this.availWidth,
    required this.nickname,
    required this.progress,
  });

  final AnimationController controller;
  final bool isEntering;
  final List<Offset> walkWaypoints;
  final Offset idlePos;
  final Offset targetPos;
  final double availWidth;
  final String nickname;
  final PlayerProgress progress;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final t = controller.value;
        var pos = idlePos;
        var hopPhase = 0.0;
        var pipeProgress = 0.0;

        if (isEntering && walkWaypoints.length >= 2) {
          if (t < 0.56) {
            final walkT = (t / 0.56).clamp(0.0, 1.0);
            final segCount = walkWaypoints.length - 1;
            final scaled = walkT * segCount;
            final segIdx = math.min(segCount - 1, scaled.floor());
            pos = Offset.lerp(
              walkWaypoints[segIdx],
              walkWaypoints[segIdx + 1],
              Curves.easeInOut.transform(scaled - segIdx),
            )!;
            hopPhase = (walkT * segCount * 2.0) % 1.0;
          } else {
            pos = targetPos;
            pipeProgress = ((t - 0.56) / 0.44).clamp(0.0, 1.0);
          }
        }

        return Positioned(
          left: (pos.dx - 36).clamp(4.0, availWidth - 76.0),
          top: pos.dy - 58,
          child: IgnorePointer(
            child: TalebeWalkerWidget(
              nickname: nickname,
              progress: progress,
              hopPhase: hopPhase,
              pipeEntryProgress: pipeProgress,
            ),
          ),
        );
      },
    );
  }
}
