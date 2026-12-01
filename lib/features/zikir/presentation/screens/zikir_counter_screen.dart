import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/layout/foldable_layout_info.dart';
import '../../../../core/layout/foldable_two_pane.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/providers/tv_mode_provider.dart';
import '../../../../core/services/cloud_sync_engine.dart';
import '../../../../core/services/screen_awake_service.dart';
import '../../../../core/services/sound_pool_service.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../../gamification/providers/gamification_providers.dart';
import '../../../kuran/providers/kuran_providers.dart';
import '../../../settings/providers/settings_provider.dart';
import '../../providers/zikir_providers.dart';
import '../widgets/add_edit_zikir_sheet.dart';
import '../widgets/zikir_arabic_prompt_and_states.dart';
import '../widgets/zikir_counter_toolbar.dart';
import '../widgets/zikir_counter_widgets.dart';
import '../widgets/zikir_detail_bottom_sheet.dart';
import '../widgets/zikir_focus_mode_view.dart';
import '../widgets/zikir_selection_sheet.dart';

class ZikirCounterScreen extends ConsumerStatefulWidget {
  final bool openSelectionSheetOnMount;

  const ZikirCounterScreen({
    super.key,
    this.openSelectionSheetOnMount = false,
  });

  @override
  ConsumerState<ZikirCounterScreen> createState() => _ZikirCounterScreenState();
}

class _ZikirCounterScreenState extends ConsumerState<ZikirCounterScreen>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  late AnimationController _animController;
  late Animation<double> _scaleAnimation;
  late AnimationController _birdLottieController;
  final FocusNode _desktopFocusNode = FocusNode();
  DateTime? _lastWheelScrollTime;
  bool _isQuickSettingsOpen = false;
  Timer? _quickSettingsTimer;
  bool _didConsumeOpenSheet = false;

  static bool get _isDesktopTarget =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.windows ||
          defaultTargetPlatform == TargetPlatform.macOS ||
          defaultTargetPlatform == TargetPlatform.linux);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 70),
      lowerBound: 0.0,
      upperBound: 0.04,
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.96).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeOut),
    );
    _birdLottieController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final isTv = ref.read(isTvModeProvider);
      if (ref.read(settingsProvider).isKeepScreenAwakeEnabled || isTv) {
        ScreenAwakeService.setKeepAwake(true);
      }
      if (mounted && (_isDesktopTarget || isTv)) {
        _desktopFocusNode.requestFocus();
      }
    });
    _consumeOpenSheetIfNeeded();
  }

  @override
  void didUpdateWidget(covariant ZikirCounterScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.openSelectionSheetOnMount && widget.openSelectionSheetOnMount) {
      _didConsumeOpenSheet = false;
      _consumeOpenSheetIfNeeded();
    } else if (!widget.openSelectionSheetOnMount) {
      _didConsumeOpenSheet = false;
    }
  }

  void _consumeOpenSheetIfNeeded() {
    if (!widget.openSelectionSheetOnMount || _didConsumeOpenSheet) return;
    _didConsumeOpenSheet = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.replace('/zikir');
      _showSwitchZikirSheet();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.inactive) {
      _flushCurrentZikir();
    }
  }

  @override
  void deactivate() {
    _flushCurrentZikir();
    super.deactivate();
  }

  void _flushCurrentZikir() {
    Future.microtask(_flushCurrentZikirAsync);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _desktopFocusNode.dispose();
    _flushCurrentZikir();
    _quickSettingsTimer?.cancel();
    _animController.dispose();
    _birdLottieController.dispose();
    Future.microtask(() {
      try {
        CloudSyncEngine.instance.read(isZikirFocusModeProvider.notifier)?.state =
            false;
      } catch (e) {
        debugPrint('[ZikirCounterScreen] reset focus mode error: $e');
      }
    });
    super.dispose();
  }

  void _openQuickSettings() {
    setState(() => _isQuickSettingsOpen = true);
    _startQuickSettingsTimer();
  }

  void _closeQuickSettings() {
    _quickSettingsTimer?.cancel();
    _quickSettingsTimer = null;
    setState(() => _isQuickSettingsOpen = false);
  }

  void _startQuickSettingsTimer() {
    _quickSettingsTimer?.cancel();
    _quickSettingsTimer = Timer(const Duration(seconds: 4), () {
      if (mounted && _isQuickSettingsOpen) {
        setState(() => _isQuickSettingsOpen = false);
      }
    });
  }

  void _resetQuickSettingsTimer() {
    if (_isQuickSettingsOpen) _startQuickSettingsTimer();
  }

  void _onTapCounter(
    ZikirCounterNotifier notifier,
    String? soundEffect,
    ZikirQuickSettingsState quickSettings,
  ) {
    _animController.forward().then((_) => _animController.reverse());
    if (quickSettings.isSoundEnabled) {
      SoundPoolService.playCounterSound(soundName: soundEffect ?? 'bulbul');
    }
    if (_birdLottieController.isAnimating) _birdLottieController.reset();
    _birdLottieController.forward(from: 0.0);
    notifier.increment(
      isInfinite: quickSettings.isInfiniteMode,
      isSoundEnabled: quickSettings.isSoundEnabled,
      isVibrationEnabled: quickSettings.isVibrationEnabled,
    );
  }

  Future<void> _flushCurrentZikirAsync() async {
    try {
      if (!mounted) return;
      final currentZikir = ref.read(currentZikirProvider);
      if (currentZikir != null) {
        await ref
            .read(zikirCounterNotifierProvider(currentZikir.id).notifier)
            .flushPending();
        CloudSyncEngine.instance
            .triggerDebouncedSync(ref, delay: const Duration(seconds: 1));
      }
    } catch (e) {
      debugPrint('[ZikirCounterScreen] _flushCurrentZikirAsync error: $e');
    }
  }

  Future<void> _showSwitchZikirSheet() async {
    await _flushCurrentZikirAsync();
    if (!mounted) return;
    await ZikirSelectionSheet.show(
      context,
      onBeforeSelectZikir: _flushCurrentZikirAsync,
    );
  }

  void _handleDesktopKeyEvent(
    KeyEvent event,
    Zikir currentZikir,
    ZikirCounterNotifier counterNotifier,
    ZikirQuickSettingsState quickSettings,
    bool spaceEnabled,
    bool enterEnabled,
    bool arrowKeysEnabled,
  ) {
    if (event is! KeyDownEvent) return;
    final isTv = ref.read(isTvModeProvider);
    final key = event.logicalKey;
    final isSelect = key == LogicalKeyboardKey.select ||
        key == LogicalKeyboardKey.gameButtonA;
    final isSpace = key == LogicalKeyboardKey.space;
    final isEnter =
        key == LogicalKeyboardKey.enter || key == LogicalKeyboardKey.numpadEnter;
    final isArrow =
        key == LogicalKeyboardKey.arrowDown || key == LogicalKeyboardKey.arrowUp;

    if (isSelect ||
        (isTv && (isSpace || isEnter || isArrow)) ||
        (isSpace && spaceEnabled) ||
        (isEnter && enterEnabled) ||
        (isArrow && arrowKeysEnabled)) {
      _onTapCounter(counterNotifier, currentZikir.soundEffect, quickSettings);
      return;
    }

    if (isTv &&
        (key == LogicalKeyboardKey.arrowLeft ||
            key == LogicalKeyboardKey.arrowRight)) {
      final zikirs = ref.read(zikirListStreamProvider).valueOrNull;
      if (zikirs != null && zikirs.length > 1) {
        final curIdx = zikirs.indexWhere((z) => z.id == currentZikir.id);
        if (curIdx != -1) {
          final delta = key == LogicalKeyboardKey.arrowRight ? 1 : -1;
          final nextIdx = (curIdx + delta + zikirs.length) % zikirs.length;
          _flushCurrentZikir();
          ref.read(selectedZikirIdProvider.notifier).select(zikirs[nextIdx].id);
        }
      }
    }
  }

  Widget _resolveMainBodyLayout({
    required FoldableLayoutInfo layout,
    required Widget arabicPromptArea,
    required Widget circularCounter,
    required Widget toolbarArea,
  }) {
    if (layout.isTabletopPosture) {
      return FoldableTwoPane(
        key: const Key('zikir_tabletop_two_pane'),
        axis: FoldableSplitAxis.vertical,
        paneSpacing: 12.0,
        minVerticalPaneHeight: 120.0,
        startPane: arabicPromptArea,
        endPane: Column(
          children: [Expanded(child: circularCounter), toolbarArea],
        ),
      );
    }
    if (layout.supportsTwoPaneHorizontal) {
      return FoldableTwoPane(
        key: const Key('zikir_horizontal_two_pane'),
        axis: FoldableSplitAxis.horizontal,
        paneProportion: 0.46,
        paneSpacing: 16.0,
        startPane: Column(
          children: [Expanded(child: arabicPromptArea), toolbarArea],
        ),
        endPane: circularCounter,
      );
    }
    return Column(
      children: [
        Expanded(flex: 4, child: arabicPromptArea),
        Expanded(flex: 6, child: circularCounter),
        toolbarArea,
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    try {
      final currentZikir = ref.watch(currentZikirProvider);
      if (currentZikir == null) {
        final zikirs = ref.watch(zikirListStreamProvider).valueOrNull ?? [];
        return ZikirLoadingScaffold(
          zikirs: zikirs,
          onSelectFirst: (id) =>
              ref.read(selectedZikirIdProvider.notifier).select(id),
        );
      }

      final counterState = ref.watch(zikirCounterNotifierProvider(currentZikir.id));
      final counterNotifier =
          ref.read(zikirCounterNotifierProvider(currentZikir.id).notifier);
      final isFocusMode = ref.watch(isZikirFocusModeProvider);
      final quickSettings = ref.watch(zikirQuickSettingsProvider);
      final settings = ref.watch(
        userSettingsProvider.select((s) => (
              desktopFullScreenClickEnabled: s.desktopFullScreenClickEnabled,
              desktopSpaceKeyEnabled: s.desktopSpaceKeyEnabled,
              desktopEnterKeyEnabled: s.desktopEnterKeyEnabled,
              desktopArrowKeysEnabled: s.desktopArrowKeysEnabled,
              desktopMouseWheelEnabled: s.desktopMouseWheelEnabled,
            )),
      );
      final colors = context.colors;
      final l10n = context.l10n;
      final layout = FoldableLayoutInfo.of(context);
      final arabicFont = ref.watch(arabicFontFamilyProvider);

      final Widget counterContent = isFocusMode
          ? ZikirFocusModeScaffold(
              layout: layout,
              currentCount: counterState.currentCount,
              scaleAnimation: _scaleAnimation,
              l10n: l10n,
              onTapCounter: () => _onTapCounter(
                  counterNotifier, currentZikir.soundEffect, quickSettings),
              onExitFocusMode: () =>
                  ref.read(isZikirFocusModeProvider.notifier).state = false,
            )
          : Scaffold(
              backgroundColor: colors.pageBackground,
              body: SafeArea(
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onTap: () {
                    if (settings.desktopFullScreenClickEnabled &&
                        _isDesktopTarget) {
                      _onTapCounter(
                          counterNotifier, currentZikir.soundEffect, quickSettings);
                    }
                  },
                  child: _resolveMainBodyLayout(
                    layout: layout,
                    arabicPromptArea: ZikirArabicPromptArea(
                      currentZikir: currentZikir,
                      currentCount: counterState.currentCount,
                      arabicFont: arabicFont,
                      isBoldArabic: ref.watch(isBoldArabicProvider),
                      arabicColor: colors.zikirArabicColor,
                      colors: colors,
                      l10n: l10n,
                      layout: layout,
                      showTargetChip: layout.isTabletopPosture,
                      onShowDetails: () => showZikirDetailBottomSheet(
                        context: context,
                        ref: ref,
                        name: currentZikir.name,
                        arabic: currentZikir.arabic,
                        category: currentZikir.category,
                      ),
                    ),
                    circularCounter: ZikirCircularCounterButton(
                      layout: layout,
                      currentZikir: currentZikir,
                      currentCount: counterState.currentCount,
                      progressValue: quickSettings.isInfiniteMode
                          ? 1.0
                          : counterState.progress,
                      scaleAnimation: _scaleAnimation,
                      birdLottieController: _birdLottieController,
                      selectedBird: ref.watch(selectedBirdItemProvider),
                      buttonInnerBg: colors.counterButtonColor,
                      colors: colors,
                      l10n: l10n,
                      onTap: () => _onTapCounter(
                          counterNotifier, currentZikir.soundEffect, quickSettings),
                      onBirdLottieLoaded: (duration) {
                        if (mounted) {
                          _birdLottieController.duration = duration;
                          _birdLottieController.value = 0.5;
                        }
                      },
                    ),
                    toolbarArea: ZikirCounterToolbar(
                      layout: layout,
                      currentZikir: currentZikir,
                      counterState: counterState,
                      counterNotifier: counterNotifier,
                      quickSettings: quickSettings,
                      quickSettingsNotifier:
                          ref.read(zikirQuickSettingsProvider.notifier),
                      isQuickSettingsOpen: _isQuickSettingsOpen,
                      isFocusMode: isFocusMode,
                      arabicFont: arabicFont,
                      headerPillBg: colors.headerBackground,
                      colors: colors,
                      onOpenQuickSettings: _openQuickSettings,
                      onCloseQuickSettings: _closeQuickSettings,
                      onResetQuickSettingsTimer: _resetQuickSettingsTimer,
                      onEnableFocusMode: () {
                        _closeQuickSettings();
                        ref.read(isZikirFocusModeProvider.notifier).state = true;
                      },
                      onSwitchZikir: _showSwitchZikirSheet,
                      onEditZikir: () async {
                        await _flushCurrentZikirAsync();
                        if (!context.mounted) return;
                        await AddEditZikirSheet.show(
                          context,
                          zikir: currentZikir,
                          onSave: (comp) => ref
                              .read(zikirCrudProvider)
                              .updateZikir(currentZikir.id, comp),
                        );
                      },
                    ),
                  ),
                ),
              ),
            );

      return KeyboardListener(
        focusNode: _desktopFocusNode,
        autofocus: true,
        onKeyEvent: (event) => _handleDesktopKeyEvent(
          event,
          currentZikir,
          counterNotifier,
          quickSettings,
          settings.desktopSpaceKeyEnabled,
          settings.desktopEnterKeyEnabled,
          settings.desktopArrowKeysEnabled,
        ),
        child: Listener(
          onPointerSignal: (pointerSignal) {
            if (pointerSignal is PointerScrollEvent &&
                settings.desktopMouseWheelEnabled) {
              final now = DateTime.now();
              if (_lastWheelScrollTime == null ||
                  now.difference(_lastWheelScrollTime!).inMilliseconds > 120) {
                _lastWheelScrollTime = now;
                _onTapCounter(
                    counterNotifier, currentZikir.soundEffect, quickSettings);
              }
            }
          },
          child: counterContent,
        ),
      );
    } catch (e, stack) {
      debugPrint('[ZikirCounterScreen] Error in build: $e\n$stack');
      return ZikirErrorRecoveryScaffold(
        error: e,
        onReload: () => setState(() {}),
      );
    }
  }
}
