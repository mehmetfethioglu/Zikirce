import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../data/models/player_progress.dart';
import '../../../../data/models/puzzle_level.dart';
import '../domain/medrese_catalog.dart';
import 'halil_sprite_direction.dart';
import 'lobby_island_state.dart';
import 'town_25d_overlays.dart';
import 'town_asset_loader.dart';
import 'town_camera_helper.dart';
import 'town_joystick_driver.dart';
import 'town_loot_models.dart';
import 'town_loot_walk_bridge.dart';
import 'town_map_data.dart';

/// Interactive 2.5D Şanlıurfa/Harran twilight lobby world fitting all 25 landmarks
/// on portrait screens, with Halil welcome stroll, follow-zoom, and Bereket Hasadı sweeps.
class Town25dWorldView extends StatefulWidget {
  const Town25dWorldView({
    super.key,
    required this.packs,
    required this.progress,
    required this.nickname,
    required this.onSelectPack,
    required this.onEnterMedrese,
    required this.onLockedMedreseTap,
    this.worldController,
    this.selectedAnchorId,
    this.daily27Completed = false,
    this.isPlusActive = false,
    this.progressedAnchorIds = const {},
    this.completedAnchorIds = const {},
    this.activePackAnchorId,
    this.lootDrops = const [],
    this.onCheckHarvestAt,
    this.onLandmarkTap,
    this.onWalkStarted,
    this.onWalkEnded,
    this.onEnterDaily27,
    this.onClearSelection,
  });

  final List<QuotePack> packs;
  final PlayerProgress progress;
  final String nickname;
  final Future<void> Function(String packId) onSelectPack;
  final Future<void> Function(QuotePack pack) onEnterMedrese;
  final void Function(QuotePack pack, MedreseSpec spec) onLockedMedreseTap;
  final TownWorldController? worldController;
  final String? selectedAnchorId;
  final bool daily27Completed;
  final bool isPlusActive;
  final Set<String> progressedAnchorIds;
  final Set<String> completedAnchorIds;
  final String? activePackAnchorId;
  final List<TownLootDrop> lootDrops;
  final Future<TownLootCollectionResult> Function(Offset halilNorm)? onCheckHarvestAt;
  final ValueChanged<TownLandmarkTap>? onLandmarkTap;
  final ValueChanged<String>? onWalkStarted;
  final void Function({String? arrivalNotice})? onWalkEnded;
  final Future<void> Function()? onEnterDaily27;
  final VoidCallback? onClearSelection;

  @override
  State<Town25dWorldView> createState() => _Town25dWorldViewState();
}

class _Town25dWorldViewState extends State<Town25dWorldView>
    with TickerProviderStateMixin {
  late LoadedTownAssets _assets;
  late TownRoadNavigator _navigator;
  late final TransformationController _transformController;
  late final AnimationController _walkController;
  late final AnimationController _cameraAnimController;
  late final TownLootWalkBridge _lootBridge;
  late final TownJoystickDriver _joystickDriver;

  bool _showJoystick = false;
  bool _isDisposed = false;
  bool _greetingScheduled = false;

  Offset _halilPos = TownMapData.fallback.nodes.first.offset;
  HalilDirection _halilDir = HalilDirection.south;
  int _walkFrame = 0;
  double _entryFade = 0.0;
  bool _isWalkingRoute = false;
  bool _followCameraDuringWalk = false;
  int _activeWalkDurationMs = 1200;
  List<Offset> _activeRoute = const [];
  Offset? _destinationRipple;

  Matrix4 _walkStartMatrix = Matrix4.identity();
  double _walkTargetScale = 2.25;
  Matrix4? _camAnimStart;
  Matrix4? _camAnimEnd;

  Size? _lastViewport;
  Size _lastStageSize = const Size(800, 600);
  Rect _lastTownRect = const Rect.fromLTWH(0, 0, 800, 600);
  double _lastTopSafe = 0.0;
  bool _cameraInitialized = false;

  @override
  void initState() {
    super.initState();
    _assets = LoadedTownAssets(mapData: TownMapData.fallback);
    _navigator = TownRoadNavigator(_assets.mapData);
    _transformController = TransformationController();
    _walkController = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))
      ..addListener(_onWalkTick);
    _cameraAnimController = AnimationController(vsync: this, duration: const Duration(milliseconds: 420))
      ..addListener(_onCameraAnimTick);
    _lootBridge = TownLootWalkBridge(
      vsync: this,
      onChanged: () { if (mounted) setState(() {}); },
    );
    _joystickDriver = TownJoystickDriver(
      vsync: this,
      onStep: _onJoystickStep,
      onStop: () { if (mounted) setState(() => _walkFrame = 0); },
    )..navigator = _navigator..currentPos = _halilPos;

    widget.worldController?.addListener(_onWorldCommand);
    _scheduleStartupGreetingWalk();
    unawaited(_loadAssets());
  }

  void _scheduleStartupGreetingWalk() {
    if (_greetingScheduled) return;
    _greetingScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _isWalkingRoute) return;
      final anchors = _assets.mapData.medreseAnchors;
      if (anchors.isEmpty || widget.packs.isEmpty) return;
      final idx = math.max(0, widget.packs.indexWhere((p) => p.id == widget.progress.selectedPackId));
      final targetPos = visibleDoorPosition(anchors[idx % anchors.length], _assets.mapData.occluders);
      final entrance = _assets.mapData.nodes.first.offset;
      _halilPos = entrance;
      _joystickDriver.currentPos = entrance;
      final route = _navigator.findPath(entrance, anchors[idx % anchors.length].doorNodeId);
      if ((targetPos - route.last).distance > 0.004) route.add(targetPos);
      unawaited(_walkAlongPath(route, durationMs: 1150, followCamera: false));
    });
  }

  Future<void> _loadAssets() async {
    final loaded = await TownAssetLoader.load();
    if (_isDisposed || !mounted) { loaded.dispose(); return; }
    final old = _assets;
    setState(() {
      _assets = loaded;
      _navigator = TownRoadNavigator(loaded.mapData);
      _joystickDriver..navigator = _navigator..walkFrames = loaded.mapData.halil.walkFrames;
    });
    old.dispose();
  }

  @override
  void didUpdateWidget(covariant Town25dWorldView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.worldController != widget.worldController) {
      oldWidget.worldController?.removeListener(_onWorldCommand);
      widget.worldController?.addListener(_onWorldCommand);
    }
    _lootBridge.onLootCountChanged(oldWidget.lootDrops.length, widget.lootDrops.length);
    if (oldWidget.progress.selectedPackId != widget.progress.selectedPackId && !_isWalkingRoute) {
      final anchors = _assets.mapData.medreseAnchors;
      final idx = math.max(0, widget.packs.indexWhere((p) => p.id == widget.progress.selectedPackId));
      if (idx < anchors.length) {
        _halilPos = visibleDoorPosition(anchors[idx], _assets.mapData.occluders);
        _joystickDriver.currentPos = _halilPos;
      }
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    widget.worldController?.removeListener(_onWorldCommand);
    _joystickDriver.dispose();
    _walkController..removeListener(_onWalkTick)..dispose();
    _cameraAnimController..removeListener(_onCameraAnimTick)..dispose();
    _lootBridge.dispose();
    _transformController.dispose();
    _assets.dispose();
    super.dispose();
  }

  void _onWorldCommand() {
    final ctrl = widget.worldController;
    if (ctrl == null || !mounted) return;
    if (ctrl.consumeRecenter()) _animateToOverviewCamera();
    final anchorId = ctrl.consumeWalkAnchorId();
    if (anchorId != null) unawaited(_executeAnchorWalk(anchorId));
    final pt = ctrl.consumeWalkPoint();
    if (pt != null) unawaited(_walkToRoadPoint(pt));
  }

  void _onCameraAnimTick() {
    if (_camAnimStart == null || _camAnimEnd == null || _lastViewport == null) return;
    _transformController.value = interpolateTownMatrix(
      _camAnimStart!, _camAnimEnd!,
      Curves.easeOutCubic.transform(_cameraAnimController.value),
      viewportW: _lastViewport!.width, viewportH: _lastViewport!.height,
      mapW: _lastStageSize.width, mapH: _lastStageSize.height,
    );
  }

  void _animateToOverviewCamera() {
    if (_lastViewport == null || !mounted) return;
    _camAnimStart = Matrix4.copy(_transformController.value);
    _camAnimEnd = computeCenteredTownMatrix(
      viewportW: _lastViewport!.width, viewportH: _lastViewport!.height,
      mapW: _lastStageSize.width, mapH: _lastStageSize.height, topSafeInset: _lastTopSafe,
    );
    _cameraAnimController.forward(from: 0.0);
  }

  void _triggerMagnetCheck(Offset pos) => _lootBridge.checkHarvestAt(
        pos: pos,
        drops: widget.lootDrops,
        onCheck: widget.onCheckHarvestAt,
      );

  void _onWalkTick() {
    if (_activeRoute.isEmpty) return;
    final t = _walkController.value;
    final sampled = _navigator.samplePolylineAt(_activeRoute, t);
    final walkFrames = math.max(1, _assets.mapData.halil.walkFrames);
    final cycles = math.max(1.0, (_activeWalkDurationMs / 1000.0) * 1.85);

    setState(() {
      _halilPos = sampled.position;
      _joystickDriver.currentPos = sampled.position;
      _halilDir = directionFromVector(sampled.tangent.dx, sampled.tangent.dy);
      _walkFrame = (t * cycles * walkFrames).floor() % walkFrames;
      _entryFade = 0.0;
    });
    _triggerMagnetCheck(sampled.position);

    if (_followCameraDuringWalk && _lastViewport != null) {
      final zoomT = Curves.easeInOutCubic.transform((t / 0.35).clamp(0.0, 1.0));
      _transformController.value = lerpTownCameraToFollow(
        startMatrix: _walkStartMatrix, halilNorm: sampled.position,
        zoomT: zoomT, targetScale: _walkTargetScale,
        viewportW: _lastViewport!.width, viewportH: _lastViewport!.height,
        mapW: _lastStageSize.width, mapH: _lastStageSize.height, townRect: _lastTownRect,
      );
    }
  }

  Future<void> _walkAlongPath(List<Offset> path, {required int durationMs, required bool followCamera}) async {
    if (path.length < 2) {
      _triggerMagnetCheck(_halilPos);
      return;
    }
    _joystickDriver.stop();
    _cameraAnimController.stop();
    _activeRoute = path;
    _isWalkingRoute = true;
    _followCameraDuringWalk = followCamera;
    _activeWalkDurationMs = durationMs;
    _walkStartMatrix = Matrix4.copy(_transformController.value);
    final baseZoom = _lastViewport != null && _lastViewport!.width < _lastViewport!.height ? 2.30 : 1.90;
    _walkTargetScale = math.max(baseZoom, _walkStartMatrix.getMaxScaleOnAxis()).clamp(1.90, 2.55);

    _walkController.duration = Duration(milliseconds: durationMs);
    _walkController.reset();
    await _walkController.forward();
    if (!mounted) return;
    setState(() {
      _isWalkingRoute = false;
      _followCameraDuringWalk = false;
      _halilPos = path.last;
      _joystickDriver.currentPos = path.last;
      _destinationRipple = null;
    });
    _triggerMagnetCheck(path.last);
  }

  Future<void> _walkToRoadPoint(Offset targetNorm) async {
    if (_isWalkingRoute) return;
    final clamped = _navigator.clampToWalkable(targetNorm, maxDist: 0.03);
    final route = _navigator.findPath(_halilPos, _navigator.nearestNodeId(clamped));
    if ((clamped - route.last).distance > 0.006) route.add(clamped);
    final dist = _navigator.polylineLength(route);
    if (dist < 0.012) { _triggerMagnetCheck(clamped); return; }
    setState(() => _destinationRipple = clamped);
    await _walkAlongPath(route, durationMs: computeWalkDurationMs(dist), followCamera: false);
  }

  TownLandmarkTap? _resolveLandmarkTap(TownBuildingAnchor anchor) => resolveTownLandmarkTap(
        anchor: anchor, mapData: _assets.mapData, packs: widget.packs,
        progress: widget.progress, isPlusActive: widget.isPlusActive,
      );

  Future<void> _executeAnchorWalk(String anchorId) async {
    if (_isWalkingRoute) return;
    final anchor = _assets.mapData.anchorById(anchorId);
    if (anchor == null) return;
    final tapInfo = _resolveLandmarkTap(anchor);
    if (tapInfo == null) return;
    if (anchor.kind == TownLandmarkKind.medrese && !tapInfo.isUnlocked) {
      widget.onLockedMedreseTap(tapInfo.pack!, tapInfo.spec!);
      return;
    }

    final route = _navigator.findPath(_halilPos, anchor.doorNodeId);
    final standSpot = visibleDoorPosition(anchor, _assets.mapData.occluders);
    if ((standSpot - route.last).distance > 0.004) route.add(standSpot);
    final walkTitle = switch (anchor.kind) {
      TownLandmarkKind.medrese => tapInfo.spec!.name,
      TownLandmarkKind.daily27 => 'Balıklıgöl • 27 Soru',
      TownLandmarkKind.monument => 'Göbeklitepe',
    };

    widget.onWalkStarted?.call(walkTitle);
    setState(() => _destinationRipple = standSpot);
    await _walkAlongPath(route, durationMs: computeWalkDurationMs(_navigator.polylineLength(route)), followCamera: true);
    if (!mounted) return;
    if (anchor.kind == TownLandmarkKind.monument) {
      widget.onWalkEnded?.call(arrivalNotice: 'Göbeklitepe • M.Ö. 9600 • Tarihin Sıfır Noktası');
      return;
    }
    if (anchor.kind == TownLandmarkKind.medrese) {
      await widget.onSelectPack(tapInfo.pack!.id);
      if (!mounted) return;
    }
    setState(() => _entryFade = 0.55);
    if (anchor.kind == TownLandmarkKind.medrese) { await widget.onEnterMedrese(tapInfo.pack!); } else { await widget.onEnterDaily27?.call(); }
    if (!mounted) return;
    setState(() => _entryFade = 0.0);
    widget.onWalkEnded?.call();
    _animateToOverviewCamera();
    _triggerMagnetCheck(_halilPos);
  }

  Future<void> _handleMapTap(TapUpDetails details, Rect townRect, List<TownBuildingAnchor> landmarks) async {
    if (_isWalkingRoute) return;
    final norm = stageToNorm(details.localPosition, townRect);
    final tappedLoot = TownLootPolicy.findTappedDrop(tapNorm: norm, drops: widget.lootDrops);
    if (tappedLoot != null) {
      widget.onClearSelection?.call();
      await _walkToRoadPoint(tappedLoot.offset);
      return;
    }

    final hit = findTappedLandmark(tapNorm: norm, landmarks: landmarks);
    if (hit != null) {
      final info = _resolveLandmarkTap(hit);
      if (info == null) return;
      if (hit.id == widget.selectedAnchorId || widget.onLandmarkTap == null) {
        await _executeAnchorWalk(hit.id);
      } else {
        widget.onLandmarkTap!(info);
      }
      return;
    }

    widget.onClearSelection?.call();
    await _walkToRoadPoint(norm);
  }

  void _onJoystickStep(Offset nextPos, HalilDirection dir, int walkFrame) {
    setState(() {
      _halilPos = nextPos;
      _joystickDriver.currentPos = nextPos;
      _halilDir = dir;
      _walkFrame = walkFrame;
    });
    _triggerMagnetCheck(nextPos);
    if (_lastViewport != null) {
      final panned = followHalilInViewport(
        current: _transformController.value, halilNorm: nextPos,
        viewportW: _lastViewport!.width, viewportH: _lastViewport!.height,
        mapW: _lastStageSize.width, mapH: _lastStageSize.height, townRect: _lastTownRect,
      );
      if (panned != null) _transformController.value = panned;
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final topSafe = MediaQuery.paddingOf(context).top;
    final botSafe = MediaQuery.paddingOf(context).bottom;
    final stage = buildTownStageDescriptors(
      mapData: _assets.mapData, packs: widget.packs,
      progress: widget.progress, isPlusActive: widget.isPlusActive,
    );

    return Semantics(
      container: true,
      label: 'Medrese şehir haritası',
      child: LayoutBuilder(
        builder: (context, constraints) {
          final vw = constraints.maxWidth;
          final vh = constraints.maxHeight;
          if (vw <= 0 || vh <= 0) return const SizedBox.shrink();
          final aspect = _assets.mapData.mapWidth / _assets.mapData.mapHeight;
          final stageSize = Size(vw, vh);
          final townRect = computeTownRect(stageSize, aspect);

          if (!_cameraInitialized || _lastViewport != Size(vw, vh)) {
            _transformController.value = computeCenteredTownMatrix(
              viewportW: vw, viewportH: vh, mapW: stageSize.width, mapH: stageSize.height, topSafeInset: topSafe,
            );
            _cameraInitialized = true;
            _lastViewport = Size(vw, vh);
            _lastStageSize = stageSize;
            _lastTownRect = townRect;
            _lastTopSafe = topSafe;
          }

          return Stack(
            children: [
              Positioned.fill(
                child: TownInteractiveStage(
                  transformController: _transformController, stageSize: stageSize, townRect: townRect,
                  isWalkingRoute: _isWalkingRoute, assets: _assets, halilPos: _halilPos, halilDir: _halilDir,
                  isWalking: _isWalkingRoute || _joystickDriver.isWalking, walkFrame: _walkFrame,
                  entryFade: _entryFade, destinationRipple: _destinationRipple,
                  landmarks: stage.landmarks, hotspots: stage.hotspots, unlockedAnchorIds: stage.unlockedIds,
                  progressedAnchorIds: widget.progressedAnchorIds, completedAnchorIds: widget.completedAnchorIds,
                  selectedAnchorId: widget.selectedAnchorId, activePackAnchorId: widget.activePackAnchorId,
                  daily27Completed: widget.daily27Completed,
                  lootDrops: widget.lootDrops, lootSpawnScale: _lootBridge.spawnScale,
                  floatingPops: _lootBridge.floatingPops, popProgress: _lootBridge.popProgress,
                  onMapTap: (details) => _handleMapTap(details, townRect, stage.landmarks),
                ),
              ),
              Positioned(
                right: 14, bottom: botSafe + 16,
                child: JoystickCornerDock(
                  showJoystick: _showJoystick, palette: palette,
                  onToggle: () {
                    if (_showJoystick) _joystickDriver.stop();
                    setState(() => _showJoystick = !_showJoystick);
                  },
                  onRecenter: _animateToOverviewCamera,
                  onJoystickChanged: (vec) { if (!_isWalkingRoute) _joystickDriver.updateInput(vec); },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
