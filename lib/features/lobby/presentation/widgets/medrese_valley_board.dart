import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../domain/medrese_catalog.dart';
import '../../world_25d/halil_sprite_direction.dart';
import 'session_board_backdrop_painter.dart';
import 'session_isometric_tile.dart';
import 'valley_halil_walker.dart';

/// Interactive green-valley cobblestone road board inside a Medrese where Halil
/// walks past 3-star session trees, sits beneath the target tree, and strolls on road taps.
class MedreseValleyBoard extends StatefulWidget {
  const MedreseValleyBoard({
    super.key,
    required this.sessions,
    required this.onTapSession,
  });

  final List<MedreseSessionNodeData> sessions;
  final void Function(MedreseSessionNodeData node) onTapSession;

  @override
  State<MedreseValleyBoard> createState() => _MedreseValleyBoardState();
}

class _MedreseValleyBoardState extends State<MedreseValleyBoard>
    with SingleTickerProviderStateMixin {
  static const double _stepY = 116.0;

  late final ScrollController _scrollController;
  late final AnimationController _walkController;
  ui.Image? _walkSheet;
  ui.Image? _idleSheet;
  bool _isDisposed = false;

  bool _initialized = false;
  bool _pendingInitialWalk = false;
  int _currentTargetIdx = 0;
  int _currentRoadIdx = 0;
  bool _sitAtEnd = true;
  List<Offset> _activeRoute = const [];
  Offset _halilPos = Offset.zero;
  Offset _sitSpot = Offset.zero;
  Offset? _destinationRipple;
  HalilDirection _halilDir = HalilDirection.north;
  int _walkFrame = 0;
  double _sitProgress = 0.0;
  bool _isWalking = false;
  bool _facingRightSeated = true;
  int _walkDurationMs = 1500;

  double _lastWidth = 0.0;
  double _lastContentH = 0.0;
  double _lastBotPad = 0.0;
  double _lastViewportH = 0.0;
  double _lastTopPad = 0.0;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    _walkController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..addListener(_onWalkTick);
    unawaited(_loadSprites());
  }

  Future<void> _loadSprites() async {
    final sprites = await loadValleyHalilSprites();
    if (_isDisposed || !mounted) {
      sprites.walk?.dispose();
      sprites.idle?.dispose();
      return;
    }
    setState(() {
      _walkSheet = sprites.walk;
      _idleSheet = sprites.idle;
    });
  }

  @override
  void didUpdateWidget(covariant MedreseValleyBoard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_initialized || _lastWidth <= 0) return;
    final nextTarget = computeHalilValleyTargetIndex(widget.sessions);
    if (nextTarget != _currentTargetIdx) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _startWalkToTarget(nextTarget, fromEntry: false);
      });
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    _walkController.removeListener(_onWalkTick);
    _walkController.dispose();
    _scrollController.dispose();
    _walkSheet?.dispose();
    _idleSheet?.dispose();
    super.dispose();
  }

  void _startWalkToTarget(int targetIdx, {required bool fromEntry}) {
    if (!mounted || widget.sessions.isEmpty || _lastWidth <= 0) return;
    final centers = _buildNodeCenters(_lastWidth, _lastContentH, _lastBotPad);
    final summit = _computeSummit(_lastWidth, _lastTopPad, centers);
    final startPos = fromEntry
        ? Offset(centers.first.dx, _lastContentH - _lastBotPad + 26.0)
        : _halilPos;
    final startIdx = fromEntry ? 0 : _currentRoadIdx;
    final route = buildHalilValleyRoute(
      startPos: startPos, startSessionIdx: startIdx, targetIndex: targetIdx,
      nodeCenters: centers, summitCenter: summit, width: _lastWidth,
    );
    final sitSpot = route.last;
    final targetRoadX = targetIdx < centers.length ? centers[targetIdx].dx : summit.dx;
    _currentTargetIdx = targetIdx;
    _currentRoadIdx = targetIdx.clamp(0, centers.length);
    _facingRightSeated = sitSpot.dx < targetRoadX;
    _beginWalk(route, sitAtEnd: true, sitSpot: sitSpot, ripple: null);
  }

  void _handleRoadTap(Offset localPos, List<Offset> centers, Offset summit, double w) {
    if (centers.isEmpty) return;
    final proj = projectTapOntoValleyRoad(tap: localPos, nodeCenters: centers, summitCenter: summit);
    if (proj.distance > 110.0) return;
    final route = buildHalilRoadStrollRoute(
      startPos: _halilPos, startIdx: _currentRoadIdx,
      targetRoadPoint: proj.point, targetIdx: proj.nearestIdx,
      nodeCenters: centers, summitCenter: summit,
    );
    if (valleyPolylineLength(route) < 10.0) return;
    _currentRoadIdx = proj.nearestIdx;
    _beginWalk(route, sitAtEnd: false, sitSpot: proj.point, ripple: proj.point);
  }

  void _beginWalk(
    List<Offset> route, {
    required bool sitAtEnd,
    required Offset sitSpot,
    required Offset? ripple,
  }) {
    final distPx = valleyPolylineLength(route);
    _activeRoute = route;
    _sitAtEnd = sitAtEnd;
    _sitSpot = sitSpot;
    _destinationRipple = ripple;
    _walkDurationMs = (900 + distPx * 3.4).round().clamp(900, 3400);
    _halilPos = route.first;
    _sitProgress = 0.0;
    _isWalking = true;
    _walkController.duration = Duration(milliseconds: _walkDurationMs);
    _walkController.forward(from: 0.0);
  }

  void _onWalkTick() {
    if (_activeRoute.isEmpty) return;
    final t = _walkController.value;
    final walkCutoff = _sitAtEnd ? 0.88 : 1.0;

    setState(() {
      if (t < walkCutoff || !_sitAtEnd) {
        final progress = (t / walkCutoff).clamp(0.0, 1.0);
        final sampled = sampleValleyRoute(_activeRoute, progress);
        final cycles = math.max(1.5, (_walkDurationMs / 1000.0) * 1.85);
        _halilPos = sampled.position;
        _halilDir = directionFromVector(sampled.tangent.dx, sampled.tangent.dy);
        _walkFrame = (progress * cycles * 8).floor() % 8;
        _sitProgress = 0.0;
        _isWalking = t < 1.0;
        if (t >= 1.0) {
          _walkFrame = 0;
          _destinationRipple = null;
        }
      } else {
        _halilPos = _sitSpot;
        _halilDir = _facingRightSeated ? HalilDirection.southEast : HalilDirection.southWest;
        _walkFrame = 0;
        _sitProgress = ((t - walkCutoff) / (1.0 - walkCutoff)).clamp(0.0, 1.0);
        _isWalking = false;
        _destinationRipple = null;
      }
    });

    if (_scrollController.hasClients && _lastContentH > _lastViewportH) {
      final maxScroll = _scrollController.position.maxScrollExtent;
      final desired = ((_lastContentH - _halilPos.dy) - _lastViewportH * 0.45).clamp(0.0, maxScroll);
      _scrollController.jumpTo(desired);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final vh = constraints.maxHeight;
        final topPad = MediaQuery.paddingOf(context).top + 196.0;
        final botPad = MediaQuery.paddingOf(context).bottom + 148.0;
        final contentH = math.max(vh, topPad + botPad + (widget.sessions.length + 1) * _stepY);
        final centers = _buildNodeCenters(w, contentH, botPad);
        final summit = _computeSummit(w, topPad, centers);

        _lastWidth = w;
        _lastContentH = contentH;
        _lastBotPad = botPad;
        _lastViewportH = vh;
        _lastTopPad = topPad;

        if (!_initialized && !_pendingInitialWalk && widget.sessions.isNotEmpty && w > 0) {
          _pendingInitialWalk = true;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            _initialized = true;
            _startWalkToTarget(computeHalilValleyTargetIndex(widget.sessions), fromEntry: true);
          });
        }

        var lastUnlockedIdx = 0;
        final threeStarIndices = <int>{};
        for (var i = 0; i < widget.sessions.length; i++) {
          if (widget.sessions[i].unlocked) lastUnlockedIdx = i;
          if (widget.sessions[i].earnedStars >= 3) threeStarIndices.add(i);
        }
        final allCompleted =
            widget.sessions.isNotEmpty && widget.sessions.every((s) => s.earnedStars > 0);

        return SingleChildScrollView(
          controller: _scrollController,
          reverse: true,
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTapUp: (details) => _handleRoadTap(details.localPosition, centers, summit, w),
            child: SizedBox(
              width: w,
              height: contentH,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: SessionBoardBackdropPainter(
                        palette: palette, isDark: isDark, nodeCenters: centers,
                        summitCenter: summit, lastUnlockedIndex: lastUnlockedIdx,
                        threeStarIndices: threeStarIndices,
                      ),
                    ),
                  ),
                  Positioned(
                    left: (summit.dx - 88.0).clamp(8.0, math.max(8.0, w - 184.0)),
                    top: summit.dy - 88.0,
                    child: BalikligolFinishTile(
                      completed: allCompleted,
                      onTap: widget.sessions.isNotEmpty ? () => widget.onTapSession(widget.sessions.last) : null,
                    ),
                  ),
                  for (var i = 0; i < widget.sessions.length; i++)
                    Positioned(
                      left: (centers[i].dx - 59).clamp(6.0, w - 124.0),
                      top: centers[i].dy - 56,
                      child: SessionIsometricTile(
                        node: widget.sessions[i],
                        onTap: () => widget.onTapSession(widget.sessions[i]),
                      ),
                    ),
                  if (_initialized)
                    Positioned.fill(
                      child: IgnorePointer(
                        child: CustomPaint(
                          key: const Key('valley_halil_paint'),
                          painter: ValleyHalilPainter(
                            walkSheet: _walkSheet, idleSheet: _idleSheet,
                            position: _halilPos, direction: _halilDir,
                            isWalking: _isWalking, walkFrame: _walkFrame,
                            sitProgress: _sitProgress, sitSpot: _sitSpot,
                            facingRightWhenSeated: _facingRightSeated,
                            destinationRipple: _destinationRipple,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  List<Offset> _buildNodeCenters(double w, double contentH, double botPad) => [
        for (var i = 0; i < widget.sessions.length; i++) _centerFor(i, w, contentH, botPad),
      ];

  Offset _computeSummit(double w, double topPad, List<Offset> centers) => Offset(
        w * 0.50,
        centers.isEmpty ? topPad : math.max(topPad - 36.0, centers.last.dy - 122.0),
      );

  Offset _centerFor(int idx, double w, double contentH, double botPad) {
    const xRhythm = [0.46, 0.64, 0.44, 0.30, 0.50, 0.68];
    return Offset(w * xRhythm[idx % xRhythm.length], contentH - botPad - 58 - idx * _stepY);
  }
}
