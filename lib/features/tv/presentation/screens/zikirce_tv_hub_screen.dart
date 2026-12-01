import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/providers/google_drive_backup_provider.dart';
import '../../../../core/providers/tv_mode_provider.dart';
import '../../../../core/services/cloud_sync_engine.dart';
import '../../../../core/services/google_oauth_sheet.dart';
import '../../../../core/services/screen_awake_service.dart';
import '../../../../core/session/session_providers.dart';
import '../../../../core/session/user_session.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../../../core/theme/theme_provider.dart';
import '../../../kuran/providers/kuran_providers.dart';
import '../../../settings/providers/settings_provider.dart';
import '../../data/tv_hub_preferences_repository.dart';
import '../../providers/tv_cast_provider.dart';
import '../widgets/tv_cast_sheet.dart';
import '../widgets/tv_hub_decorations.dart';
import '../widgets/tv_hub_juz_strip_and_body.dart';
import '../widgets/tv_hub_modals.dart';
import '../widgets/tv_hub_top_bar.dart';

/// Android TV / Google TV Yalın 10-Foot UI Ana Ekranı.
class ZikirceTvHubScreen extends ConsumerStatefulWidget {
  final int initialSection;

  const ZikirceTvHubScreen({super.key, this.initialSection = 0});

  @override
  ConsumerState<ZikirceTvHubScreen> createState() => _ZikirceTvHubScreenState();
}

class _ZikirceTvHubScreenState extends ConsumerState<ZikirceTvHubScreen> {
  final FocusNode _mukabeleHeroFocusNode = FocusNode(debugLabel: 'MukabeleHero');
  final FocusNode _mushafHeroFocusNode = FocusNode(debugLabel: 'MushafHero');
  final TvHubPreferencesRepository _prefsRepo = const TvHubPreferencesRepository();

  bool _isGoogleSignedIn = false;
  String _googleUserEmail = '';
  Timer? _autoCastPromptTimer;

  @override
  void initState() {
    super.initState();
    _refreshGoogleAuthState();
    _loadIndependentMushafProgress();
    unawaited(ScreenAwakeService.setKeepAwake(true));

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final castNotifier = ref.read(tvCastProvider.notifier);
      final castState = ref.read(tvCastProvider);
      if (castState.pendingAutoPrompt &&
          !TvModeService.isHardwareTv &&
          castState.isSupported) {
        castNotifier.consumeAutoPrompt();
        _autoCastPromptTimer?.cancel();
        _autoCastPromptTimer = Timer(const Duration(milliseconds: 350), () async {
          if (!mounted) return;
          await castNotifier.refreshStatus();
          if (!mounted) return;
          final latest = ref.read(tvCastProvider);
          if (!TvModeService.isHardwareTv &&
              latest.isSupported &&
              !latest.isVisualMirroring) {
            unawaited(TvCastSheet.show(context));
          }
        });
      }
    });
  }

  Future<void> _loadIndependentMushafProgress() async {
    final savedPage = await _prefsRepo.loadIndependentMushafPage();
    if (savedPage != null && mounted) {
      ref.read(currentMushafPageProvider.notifier).state = savedPage;
    }
  }

  @override
  void dispose() {
    _autoCastPromptTimer?.cancel();
    _mukabeleHeroFocusNode.dispose();
    _mushafHeroFocusNode.dispose();
    super.dispose();
  }

  Future<void> _exitTvMode() async {
    await ref.read(isTvModeProvider.notifier).setTvMode(false);
    try {
      final keepAwake = ref.read(settingsProvider).isKeepScreenAwakeEnabled;
      unawaited(ScreenAwakeService.setKeepAwake(keepAwake));
    } catch (e) {
      debugPrint('[ZikirceTvHub] restore keepAwake notice: $e');
    }
  }

  Future<void> _refreshGoogleAuthState() async {
    try {
      final driveService = ref.read(googleDriveBackupServiceProvider);
      final signedIn = await driveService.isSignedIn();
      final email = await driveService.getUserEmail() ?? '';
      if (mounted) {
        setState(() {
          _isGoogleSignedIn = signedIn;
          _googleUserEmail = email;
        });
      }
    } catch (e) {
      debugPrint('[ZikirceTvHub] refresh auth state notice: $e');
    }
  }

  Future<void> _handleGoogleCloudButton() async {
    if (!_isGoogleSignedIn) {
      final activeSession = ref.read(activeSessionProvider);
      final success = await GoogleOAuthSheet.startOAuth(
        context,
        sessionId: activeSession.id,
      );
      if (success) {
        final email = await _prefsRepo.loadSessionGoogleEmail(
          activeSession.id,
          isDefaultSession: activeSession.id == UserSession.defaultSessionId,
        );
        if (email != null && email.isNotEmpty) {
          final updated = activeSession.copyWith(isCloud: true, email: email);
          await ref.read(sessionProvider.notifier).updateSession(updated);
        }
        await _refreshGoogleAuthState();
        if (mounted) {
          unawaited(CloudSyncEngine.instance.pullAndMerge(ref, force: true));
        }
      }
    } else {
      await CloudSyncEngine.instance.pullAndMerge(ref, force: true);
      await _refreshGoogleAuthState();
    }
  }

  void _cycleZikirceTheme() {
    final currentKey = ref.read(themeNotifierProvider);
    final nextKey = currentKey == AppThemeKeys.greenLight
        ? AppThemeKeys.creamLight
        : (currentKey == AppThemeKeys.creamLight
            ? AppThemeKeys.dark
            : AppThemeKeys.greenLight);
    ref.read(themeNotifierProvider.notifier).setTheme(nextKey);
  }

  Future<void> _openMukabele(int page) async {
    await context.push('/mukabele?page=$page');
    if (mounted) _mukabeleHeroFocusNode.requestFocus();
  }

  Future<void> _openMushaf(int page) async {
    await context.push('/mushaf?page=$page');
    if (mounted) _mushafHeroFocusNode.requestFocus();
  }

  void _openJuzActionModal(int juzNumber, int startPage) {
    showTvHubJuzActionModal(
      context: context,
      juzNumber: juzNumber,
      startPage: startPage,
      onStartMukabele: () {
        ref.read(mukabeleSyncProvider.notifier).saveProgress(startPage);
        context.push('/mukabele?page=$startPage&juz=$juzNumber');
      },
      onStartMushaf: () async {
        ref.read(currentMushafPageProvider.notifier).state = startPage;
        await _prefsRepo.saveIndependentMushafPage(startPage);
        if (mounted) {
          context.push('/mushaf?page=$startPage');
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final themeKey = ref.watch(themeNotifierProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final syncState = ref.watch(cloudSyncProvider);
    final isCastSupported = !TvModeService.isHardwareTv &&
        ref.watch(tvCastProvider.select((s) => s.isSupported));

    return PopScope(
      canPop: TvModeService.isHardwareTv,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !TvModeService.isHardwareTv) unawaited(_exitTvMode());
      },
      child: Scaffold(
        backgroundColor: colors.pageBackground,
        body: Stack(
          fit: StackFit.expand,
          children: [
            IgnorePointer(
              child: CustomPaint(
                painter: ZikirceSeljukBackgroundPainter(
                  accentColor: colors.accent,
                  isDark: isDark,
                ),
              ),
            ),
            SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final maxW = constraints.maxWidth;
                  final maxH = constraints.maxHeight;
                  final isCompactWidth = maxW < 900;
                  final useTwoRowTopBar = maxW < (isCastSupported ? 1180 : 1040);
                  final isPortraitCompact = maxW < 640;
                  final isCompactHeight = maxH < 520;
                  final useScrollableBody = isPortraitCompact || isCompactHeight;

                  return Padding(
                    padding: isCompactWidth
                        ? const EdgeInsets.fromLTRB(14, 10, 14, 12)
                        : const EdgeInsets.fromLTRB(24, 14, 24, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TvHubTopBar(
                          colors: colors,
                          isDark: isDark,
                          themeKey: themeKey,
                          syncState: syncState,
                          isGoogleSignedIn: _isGoogleSignedIn,
                          googleUserEmail: _googleUserEmail,
                          maxWidth: maxW,
                          isCompactWidth: isCompactWidth,
                          useTwoRowTopBar: useTwoRowTopBar,
                          onExitTvMode: _exitTvMode,
                          onOpenSurahDialog: () => showTvHubSurahSelectorDialog(
                            context: context,
                            onSelectSurah: _openJuzActionModal,
                          ),
                          onHandleCloudButton: _handleGoogleCloudButton,
                          onCycleTheme: _cycleZikirceTheme,
                        ),
                        SizedBox(height: isCompactWidth ? 12 : 14),
                        Expanded(
                          child: TvHubBodyLayout(
                            colors: colors,
                            isDark: isDark,
                            maxWidth: maxW,
                            maxHeight: maxH,
                            isCompactWidth: isCompactWidth,
                            isPortraitCompact: isPortraitCompact,
                            isCompactHeight: isCompactHeight,
                            useScrollableBody: useScrollableBody,
                            mukabeleHeroFocusNode: _mukabeleHeroFocusNode,
                            mushafHeroFocusNode: _mushafHeroFocusNode,
                            onOpenMukabele: _openMukabele,
                            onOpenMushaf: _openMushaf,
                            onSelectJuz: _openJuzActionModal,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
