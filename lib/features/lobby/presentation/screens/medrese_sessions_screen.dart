import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/core_providers.dart';
import '../../../../data/models/puzzle_level.dart';
import '../../../atelier/presentation/screens/atelier_screen.dart';
import '../../../monetization/state/monetization_controller.dart';
import '../../../progress/state/progress_controller.dart';
import '../../../runner/domain/runner_economy_controller.dart';
import '../../../runner/presentation/medrese_directory_sheet.dart';
import '../../../runner/presentation/runner_3d_webview.dart';
import '../../../session/presentation/screens/session_screen.dart';
import '../../domain/medrese_catalog.dart';
import '../../domain/medrese_library_models.dart';
import '../../world_25d/town_twilight_palette.dart';
import '../widgets/medrese_callout_and_unlock.dart';
import '../widgets/medrese_library_fallback_view.dart';
import '../widgets/medrese_library_hud.dart';

/// 3D Medrese Library Hall (single shared WebGL2 stage with 23 Eser shelves &
/// horizontal session books, plus a lightweight 2D bookshelf fallback).
class MedreseSessionsScreen extends ConsumerStatefulWidget {
  const MedreseSessionsScreen({
    super.key,
    required this.packId,
    this.embeddedIn3dStage = false,
    this.bridgeHandle,
    this.libraryEvents,
    this.onExit,
    this.onSessionActiveChanged,
  });

  final String packId;
  final bool embeddedIn3dStage;
  final Runner3dBridgeHandle? bridgeHandle;
  final Stream<MedreseLibraryBridgeEvent>? libraryEvents;
  final VoidCallback? onExit;
  final ValueChanged<bool>? onSessionActiveChanged;

  @override
  ConsumerState<MedreseSessionsScreen> createState() =>
      _MedreseSessionsScreenState();
}

class _MedreseSessionsScreenState extends ConsumerState<MedreseSessionsScreen> {
  late String _focusedPackId = widget.packId;
  StreamSubscription<MedreseLibraryBridgeEvent>? _librarySub;
  String? _lastSyncedJson;

  @override
  void initState() {
    super.initState();
    _subscribeEvents();
  }

  @override
  void didUpdateWidget(covariant MedreseSessionsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.libraryEvents != widget.libraryEvents) {
      unawaited(_librarySub?.cancel());
      _subscribeEvents();
    }
    if (!widget.embeddedIn3dStage && oldWidget.packId != widget.packId) {
      _focusedPackId = widget.packId;
    }
  }

  void _subscribeEvents() {
    final stream = widget.libraryEvents;
    if (stream == null) return;
    _librarySub = stream.listen(_onBridgeEvent);
  }

  @override
  void dispose() {
    unawaited(_librarySub?.cancel());
    super.dispose();
  }

  void _onBridgeEvent(MedreseLibraryBridgeEvent event) {
    if (!mounted) return;
    final levelRepo = ref.read(levelRepositoryProvider);
    final progress = ref.read(progressControllerProvider).progress;
    final isPlus = ref.read(monetizationControllerProvider).entitlement.isPlusActive;
    final packs = levelRepo.packs;

    switch (event.action) {
      case MedreseLibraryBridgeAction.shelfFocused:
        _applyShelfFocus(event.packId, sync3d: false);
      case MedreseLibraryBridgeAction.lockedShelfTapped:
        final idx = packs.indexWhere((p) => p.id == event.packId);
        if (idx >= 0) {
          final pack = packs[idx];
          final spec = MedreseCatalog.forPack(pack, index: idx);
          _openUnlockSheet(pack, spec, levelRepo.levelsInPack(pack.id).length);
        }
      case MedreseLibraryBridgeAction.lockedBookTapped:
        final num = event.sessionNumber ?? 2;
        _showSnack('Önce ${num > 1 ? num - 1 : 1}. oturumu tamamla!');
      case MedreseLibraryBridgeAction.bookSelected:
        final pack = levelRepo.packById(event.packId);
        if (pack == null) return;
        final unlocked =
            isPlus || pack.price == 0 || progress.unlockedPackIds.contains(pack.id);
        if (!unlocked) return;
        final sessions = MedreseCatalog.buildSessions(
          pack: pack,
          packLevels: levelRepo.levelsInPack(pack.id),
          progress: progress,
        );
        final idx = event.sessionIndex ?? 0;
        final node = (idx >= 0 && idx < sessions.length)
            ? sessions[idx]
            : sessions.firstOrNull;
        if (node != null) {
          unawaited(_launchSession(pack.id, progress.selectedSessionQuoteCount, node));
        }
    }
  }

  void _applyShelfFocus(String packId, {required bool sync3d}) {
    if (_focusedPackId != packId) {
      setState(() => _focusedPackId = packId);
    }
    if (sync3d && widget.embeddedIn3dStage) {
      widget.bridgeHandle?.focusMedreseShelf(packId);
    }
    final levelRepo = ref.read(levelRepositoryProvider);
    final pack = levelRepo.packById(packId);
    if (pack == null) return;
    final progress = ref.read(progressControllerProvider).progress;
    final isPlus = ref.read(monetizationControllerProvider).entitlement.isPlusActive;
    final unlocked =
        isPlus || pack.price == 0 || progress.unlockedPackIds.contains(pack.id);
    if (unlocked) {
      unawaited(
        ref.read(progressControllerProvider.notifier).selectPack(pack.id, bypassLock: isPlus),
      );
    }
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), duration: const Duration(seconds: 2)),
    );
  }

  void _handleExit() {
    if (widget.onExit != null) {
      widget.onExit!();
    } else {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final progress = ref.watch(progressControllerProvider.select((s) => s.progress));
    final controller = ref.read(progressControllerProvider.notifier);
    final levelRepo = ref.watch(levelRepositoryProvider);
    final packs = levelRepo.packs;
    if (packs.isEmpty) {
      return const Center(child: Text('Medrese bulunamadı'));
    }

    final isPlusActive = ref.watch(
      monetizationControllerProvider.select((s) => s.entitlement.isPlusActive),
    );
    final bonusSeconds = ref.watch(
      runnerEconomyControllerProvider.select((s) => s.sessionBonusTimeSeconds),
    );

    final payload = MedreseLibraryPayload.fromState(
      packs: packs,
      progress: progress,
      isPlusActive: isPlusActive,
      levelsForPack: levelRepo.levelsInPack,
      focusedPackId: _focusedPackId,
      runnerBonusSeconds: bonusSeconds,
    );
    final shelfIdx = payload.shelfIndexOf(_focusedPackId);
    final shelf = payload.shelves[shelfIdx];
    final pack = packs[shelfIdx];
    final spec = MedreseCatalog.forPack(pack, index: shelfIdx);
    final sessions = MedreseCatalog.buildSessions(
      pack: pack,
      packLevels: levelRepo.levelsInPack(pack.id),
      progress: progress,
    );
    final currentNode = sessions.where((n) => n.isCurrent).firstOrNull ??
        sessions.firstOrNull;

    if (widget.embeddedIn3dStage) {
      final json = payload.toJsonString();
      if (_lastSyncedJson != null && _lastSyncedJson != json) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) widget.bridgeHandle?.updateMedreseLibrary(json);
        });
      }
      _lastSyncedJson = json;
    }

    final stackContent = Stack(
      fit: StackFit.expand,
      children: [
        if (!widget.embeddedIn3dStage)
          Positioned.fill(
            child: MedreseLibraryFallbackView(
              payload: payload,
              onShelfFocused: (id) => _applyShelfFocus(id, sync3d: false),
              onTapLockedShelf: (sh) => _openUnlockSheet(pack, spec, levelRepo.levelsInPack(sh.packId).length),
              onTapBook: (sh, b) {
                if (!b.unlocked) {
                  _showSnack('Önce ${b.sessionNumber - 1}. oturumu tamamla!');
                  return;
                }
                final node = sessions.where((s) => s.sessionIndex == b.sessionIndex).firstOrNull;
                if (node != null) {
                  unawaited(_launchSession(sh.packId, progress.selectedSessionQuoteCount, node));
                }
              },
            ),
          ),
        ...buildMedreseLibraryHudOverlays(
          padding: MediaQuery.paddingOf(context),
          spec: spec,
          shelf: shelf,
          shelfIdx: shelfIdx,
          totalShelves: payload.shelves.length,
          currentNode: currentNode,
          quoteCount: progress.selectedSessionQuoteCount,
          runnerBonusSeconds: bonusSeconds,
          playerCoins: progress.coins,
          onBack: _handleExit,
          onOpenDirectory: () => showMedreseDirectorySheet(
            context: context,
            packs: packs,
            progress: progress,
            isPlusActive: isPlusActive,
            levelsForPack: levelRepo.levelsInPack,
            onSelect: (picked, pickedSpec, unlocked) {
              _applyShelfFocus(picked.id, sync3d: true);
              if (!unlocked) {
                _openUnlockSheet(picked, pickedSpec, levelRepo.levelsInPack(picked.id).length);
              }
            },
          ),
          onStepPrev: () => _applyShelfFocus(payload.shelves[shelfIdx - 1].packId, sync3d: true),
          onStepNext: () => _applyShelfFocus(payload.shelves[shelfIdx + 1].packId, sync3d: true),
          onUnlockShelf: () => _openUnlockSheet(pack, spec, levelRepo.levelsInPack(pack.id).length),
          onQuoteCountChanged: controller.setSessionQuoteCount,
          onStartSession: () {
            if (currentNode != null) {
              unawaited(_launchSession(pack.id, progress.selectedSessionQuoteCount, currentNode));
            }
          },
        ),
      ],
    );

    if (widget.embeddedIn3dStage) {
      return PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _handleExit();
        },
        child: stackContent,
      );
    }

    return Scaffold(
      backgroundColor: TownTwilightPalette.courtyardMid,
      body: stackContent,
    );
  }

  void _openUnlockSheet(QuotePack pack, MedreseSpec spec, int quoteCount) {
    final controller = ref.read(progressControllerProvider.notifier);
    final coins = ref.read(progressControllerProvider).progress.coins;
    showLockedMedreseSheet(
      context: context,
      pack: pack,
      spec: spec,
      playerCoins: coins,
      quoteCount: quoteCount,
      onPurchase: () => controller.purchasePack(pack.id),
      onOpenAtelier: () => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const AtelierScreen()),
      ),
    );
  }

  Future<void> _launchSession(
    String packId,
    int quoteCount,
    MedreseSessionNodeData node,
  ) async {
    final bonusSeconds = await ref
        .read(runnerEconomyControllerProvider.notifier)
        .consumeSessionBonusSeconds();
    if (!mounted) return;
    widget.onSessionActiveChanged?.call(true);
    try {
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
    } finally {
      widget.onSessionActiveChanged?.call(false);
    }
  }
}
