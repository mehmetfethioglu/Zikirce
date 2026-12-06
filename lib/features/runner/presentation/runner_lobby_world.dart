import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/core_providers.dart';
import '../../../core/services/sound_service.dart';
import '../../lobby/domain/medrese_catalog.dart';
import '../../progress/state/progress_controller.dart';
import '../domain/runner_3d_bridge_models.dart';
import '../domain/runner_economy_controller.dart';
import '../domain/runner_engine.dart';
import '../domain/runner_predator_catalog.dart';
import 'runner_3d_webview.dart';
import 'runner_hud_overlay.dart';
import 'runner_perspective_painter.dart';

/// Option C Real-Time 3D Temple-Run Lobby world backed by Three.js WebGL2
/// (with lightweight pure-Dart CustomPaint fallback during headless widget tests).
class RunnerLobbyWorld extends ConsumerStatefulWidget {
  const RunnerLobbyWorld({
    super.key,
    required this.activeSpec,
    required this.onEnterMedrese,
    required this.onEnterDaily27,
    this.onRunActiveChanged,
    this.topInset = 76,
    this.bottomInset = 72,
  });

  final MedreseSpec activeSpec;
  final VoidCallback onEnterMedrese;
  final VoidCallback onEnterDaily27;
  final ValueChanged<bool>? onRunActiveChanged;
  final double topInset;
  final double bottomInset;

  @override
  ConsumerState<RunnerLobbyWorld> createState() => _RunnerLobbyWorldState();
}

class _RunnerLobbyWorldState extends ConsumerState<RunnerLobbyWorld>
    with SingleTickerProviderStateMixin {
  final RunnerEngine _fallbackEngine = RunnerEngine();
  final Runner3dBridgeHandle _bridgeHandle = Runner3dBridgeHandle();
  late final Ticker _fallbackTicker;
  Duration? _lastElapsed;
  ui.Image? _halilWalkSheet;
  Runner3dHudSnapshot _hud3d = const Runner3dHudSnapshot();
  int _lastEarnedBonusSeconds = 0;
  bool _outcomeRecorded = false;
  bool _swipeHandledInDrag = false;

  @override
  void initState() {
    super.initState();
    final economy = ref.read(runnerEconomyControllerProvider);
    final initialPredator =
        PredatorCatalog.activeForDistance(economy.totalRunMeters.toDouble()).kind;
    _hud3d = Runner3dHudSnapshot(
      phase: RunnerPhase.idleAtGate,
      remainingRunSeconds: economy.effectiveNextRunSeconds,
      predatorKind: initialPredator,
    );
    _fallbackEngine.resetToIdle(
      runSeconds: economy.effectiveNextRunSeconds,
      startingTotalMeters: economy.totalRunMeters,
    );
    _fallbackTicker = createTicker(_onFallbackTick);
    if (!ref.read(runner3dEnabledProvider)) {
      unawaited(_loadFallbackSprites());
    } else {
      _bridgeHandle.resetToIdle(
        economy.effectiveNextRunSeconds,
        economy.totalRunMeters,
      );
    }
  }

  Future<ui.Image?> _decodeAssetImage(String path) async {
    try {
      final data = await rootBundle.load(path);
      final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
      final frame = await codec.getNextFrame();
      return frame.image;
    } catch (_) {
      return null;
    }
  }

  Future<void> _loadFallbackSprites() async {
    final walk = await _decodeAssetImage('assets/world_25d/halil_walk_sheet.webp');
    if (!mounted) {
      walk?.dispose();
      return;
    }
    setState(() => _halilWalkSheet = walk);
  }

  @override
  void dispose() {
    _fallbackTicker.dispose();
    _halilWalkSheet?.dispose();
    super.dispose();
  }

  void _startRun() {
    final economy = ref.read(runnerEconomyControllerProvider);
    _outcomeRecorded = false;
    _lastEarnedBonusSeconds = 0;
    _lastElapsed = null;
    widget.onRunActiveChanged?.call(true);

    if (ref.read(runner3dEnabledProvider)) {
      _hud3d = Runner3dHudSnapshot(
        phase: RunnerPhase.running,
        remainingRunSeconds: economy.effectiveNextRunSeconds,
        predatorKind:
            PredatorCatalog.activeForDistance(economy.totalRunMeters.toDouble()).kind,
      );
      _bridgeHandle.startRun(
        economy.effectiveNextRunSeconds,
        economy.totalRunMeters,
      );
    } else {
      _fallbackEngine.startRun(
        runSeconds: economy.effectiveNextRunSeconds,
        startingTotalMeters: economy.totalRunMeters,
      );
      if (!_fallbackTicker.isActive) {
        _fallbackTicker.start();
      }
    }
    setState(() {});
  }

  void _resetToIdle() {
    final economy = ref.read(runnerEconomyControllerProvider);
    if (ref.read(runner3dEnabledProvider)) {
      _hud3d = Runner3dHudSnapshot(
        phase: RunnerPhase.idleAtGate,
        remainingRunSeconds: economy.effectiveNextRunSeconds,
        predatorKind:
            PredatorCatalog.activeForDistance(economy.totalRunMeters.toDouble()).kind,
      );
      _bridgeHandle.resetToIdle(
        economy.effectiveNextRunSeconds,
        economy.totalRunMeters,
      );
    } else {
      _fallbackEngine.resetToIdle(
        runSeconds: economy.effectiveNextRunSeconds,
        startingTotalMeters: economy.totalRunMeters,
      );
    }
    setState(() {});
  }

  void _playSoundEvent(String name) {
    final soundEnabled = ref.read(progressControllerProvider).progress.soundEnabled;
    if (!soundEnabled) return;
    final sound = ref.read(soundServiceProvider);
    switch (name) {
      case 'coin':
        unawaited(sound.play(GameSound.bonus));
      case 'sanctuary':
        unawaited(sound.play(GameSound.victory));
      case 'stumble':
      case 'caught':
      case 'timeout':
        unawaited(sound.play(GameSound.invalid));
    }
  }

  void _on3dFinished(Runner3dHudSnapshot snapshot) {
    if (!mounted) return;
    setState(() => _hud3d = snapshot);
    if (_outcomeRecorded) return;
    _outcomeRecorded = true;
    widget.onRunActiveChanged?.call(false);
    unawaited(_persistRunOutcome(
      distanceMeters: snapshot.distanceMeters,
      coinsCollected: snapshot.coinsCollected,
      remainingRunSeconds: snapshot.remainingRunSeconds,
    ));
  }

  void _onFallbackTick(Duration elapsed) {
    if (!mounted) return;
    final dt = _lastElapsed == null
        ? 0.016
        : ((elapsed - _lastElapsed!).inMicroseconds / 1000000.0).clamp(0.001, 0.05);
    _lastElapsed = elapsed;

    final events = _fallbackEngine.step(dt);
    if (events.coinCollected) _playSoundEvent('coin');
    if (events.stumbled) _playSoundEvent('stumble');
    if (events.enteredSanctuary) _playSoundEvent('sanctuary');
    if (events.caught || events.timedOut) _playSoundEvent('caught');

    final st = _fallbackEngine.state;
    if (st.isFinished && !_outcomeRecorded) {
      _outcomeRecorded = true;
      _fallbackTicker.stop();
      widget.onRunActiveChanged?.call(false);
      unawaited(_persistRunOutcome(
        distanceMeters: st.distanceMeters.round(),
        coinsCollected: st.coinsCollected,
        remainingRunSeconds: st.remainingRunSeconds.floor(),
      ));
    }
    setState(() {});
  }

  Future<void> _persistRunOutcome({
    required int distanceMeters,
    required int coinsCollected,
    required int remainingRunSeconds,
  }) async {
    final bonusDelta =
        await ref.read(runnerEconomyControllerProvider.notifier).recordRunResult(
              distanceMeters: distanceMeters,
              coinsCollected: coinsCollected,
              remainingRunSeconds: remainingRunSeconds,
            );
    if (!mounted) return;
    setState(() => _lastEarnedBonusSeconds = bonusDelta);
  }

  void _handleFallbackHorizontal(DragUpdateDetails d) {
    if (_swipeHandledInDrag || !_fallbackEngine.state.isActiveRun) return;
    if (d.delta.dx < -10) {
      _swipeHandledInDrag = true;
      _fallbackEngine.moveLeft();
      setState(() {});
    } else if (d.delta.dx > 10) {
      _swipeHandledInDrag = true;
      _fallbackEngine.moveRight();
      setState(() {});
    }
  }

  void _handleFallbackVertical(DragUpdateDetails d) {
    if (_swipeHandledInDrag || !_fallbackEngine.state.isActiveRun) return;
    if (d.delta.dy < -10) {
      _swipeHandledInDrag = true;
      _fallbackEngine.jump();
      setState(() {});
    } else if (d.delta.dy > 10) {
      _swipeHandledInDrag = true;
      _fallbackEngine.slide();
      setState(() {});
    }
  }

  void _handleFallbackTap(TapUpDetails details, BoxConstraints constraints) {
    if (!_fallbackEngine.state.isActiveRun) return;
    final relX = details.localPosition.dx / constraints.maxWidth;
    if (relX < 0.36) {
      _fallbackEngine.moveLeft();
    } else if (relX > 0.64) {
      _fallbackEngine.moveRight();
    } else {
      _fallbackEngine.jump();
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final use3d = ref.watch(runner3dEnabledProvider);
    final economy = ref.watch(runnerEconomyControllerProvider);
    final st = _fallbackEngine.state;

    final phase = use3d ? _hud3d.phase : st.phase;
    final isRunning = use3d ? _hud3d.isActiveRun : st.isActiveRun;
    final isFinished = use3d ? _hud3d.isFinished : st.isFinished;
    final runDistance = use3d ? _hud3d.distanceMeters : st.distanceMeters.round();
    final runSeconds = use3d ? _hud3d.remainingRunSeconds : st.remainingRunSeconds.ceil();
    final coinsNow = use3d ? _hud3d.coinsCollected : st.coinsCollected;
    final predator = use3d ? _hud3d.activePredator : st.activePredator;
    final liveBonusTotal =
        (economy.sessionBonusTimeSeconds + (isRunning ? coinsNow : 0))
            .clamp(0, RunnerEconomyState.maxSessionBonusSeconds);

    return Stack(
      fit: StackFit.expand,
      children: [
        if (use3d)
          Runner3dWebView(
            bridgeHandle: _bridgeHandle,
            onHudUpdate: (snap) {
              if (mounted) setState(() => _hud3d = snap);
            },
            onEvent: _playSoundEvent,
            onFinished: _on3dFinished,
          )
        else
          LayoutBuilder(
            builder: (context, constraints) => GestureDetector(
              behavior: HitTestBehavior.opaque,
              onHorizontalDragStart: (_) => _swipeHandledInDrag = false,
              onHorizontalDragUpdate: _handleFallbackHorizontal,
              onVerticalDragStart: (_) => _swipeHandledInDrag = false,
              onVerticalDragUpdate: _handleFallbackVertical,
              onTapUp: (d) => _handleFallbackTap(d, constraints),
              child: CustomPaint(
                painter: RunnerPerspectivePainter(
                  state: st,
                  halilWalkSheet: _halilWalkSheet,
                ),
              ),
            ),
          ),
        Positioned(
          left: 16,
          right: 16,
          top: MediaQuery.paddingOf(context).top + widget.topInset,
          child: IgnorePointer(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                RunnerTopMetricsBar(
                  distanceMeters: isRunning ? runDistance : economy.totalRunMeters,
                  remainingRunSeconds:
                      isRunning ? runSeconds : economy.effectiveNextRunSeconds,
                  sessionBonusSeconds: liveBonusTotal,
                  isLowTime: isRunning && runSeconds <= 9,
                ),
                if (isRunning) ...[
                  const SizedBox(height: 8),
                  RunnerPredatorWarningBanner(
                    phase: phase,
                    predator: predator,
                  ),
                ],
              ],
            ),
          ),
        ),
        if (phase == RunnerPhase.idleAtGate)
          Positioned(
            left: 14,
            right: 14,
            bottom: MediaQuery.paddingOf(context).bottom + widget.bottomInset,
            child: RunnerIdleLaunchDock(
              activeSpec: widget.activeSpec,
              economy: economy,
              onStartRun: _startRun,
              onEnterMedrese: widget.onEnterMedrese,
              onEnterDaily27: widget.onEnterDaily27,
            ),
          ),
        if (isFinished)
          Positioned.fill(
            child: ColoredBox(
              color: const Color(0x66060D10),
              child: RunnerOutcomeOverlay(
                phase: phase,
                distanceMeters: runDistance,
                earnedBonusSeconds: _lastEarnedBonusSeconds,
                totalBankedBonusSeconds: economy.sessionBonusTimeSeconds,
                predator: predator,
                onEnterMedrese: () {
                  _resetToIdle();
                  widget.onEnterMedrese();
                },
                onReplayRun: _startRun,
              ),
            ),
          ),
      ],
    );
  }
}
