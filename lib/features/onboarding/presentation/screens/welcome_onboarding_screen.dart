import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/core_providers.dart';
import '../../../../core/services/sound_service.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/tactile_game_button.dart';
import '../../../../data/models/cloud_models.dart';
import '../../../progress/state/progress_controller.dart';
import '../../../stats/presentation/widgets/cloud_recovery_sheets.dart';
import '../widgets/onboarding_account_step.dart';
import '../widgets/onboarding_quick_play_step.dart';
import '../widgets/onboarding_story_pages.dart';

class WelcomeOnboardingScreen extends ConsumerStatefulWidget {
  const WelcomeOnboardingScreen({super.key, this.isReplay = false});

  final bool isReplay;

  @override
  ConsumerState<WelcomeOnboardingScreen> createState() =>
      _WelcomeOnboardingScreenState();
}

class _WelcomeOnboardingScreenState
    extends ConsumerState<WelcomeOnboardingScreen> {
  static const List<String> _suggestedNames = ['Kâtip', 'Seyyah', 'Ehl-i Dil'];

  late final PageController _pageController;
  late final TextEditingController _nameController;
  int _pageIndex = 0;
  String? _validationError;
  bool _submitting = false;
  bool _authBusy = false;
  AuthProviderType? _linkedProvider;
  String? _authError;

  int get _storyCount => 3;
  int get _totalPages => widget.isReplay ? _storyCount : _storyCount + 1;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    final current = ref.read(cloudSyncServiceProvider).identity.nickname;
    final prefill =
        current.startsWith('Okur #') || current == 'Okur' ? '' : current;
    _nameController = TextEditingController(text: prefill);
  }

  @override
  void dispose() {
    _pageController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting || _authBusy) return;
    final trimmed = _nameController.text.trim();
    if (trimmed.length < 2) {
      setState(() {
        _validationError = 'Lütfen en az 2 karakterlik bir oyuncu adı yaz.';
      });
      return;
    }

    setState(() {
      _submitting = true;
      _validationError = null;
      _authError = null;
    });

    final cloudSync = ref.read(cloudSyncServiceProvider);
    final claim = await cloudSync.claimNickname(trimmed);
    if (!claim.ok && claim.isTaken) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _validationError = claim.message ??
            'Bu kullanıcı adı başka bir oyuncu tarafından kullanılıyor.';
      });
      return;
    }
    ref.read(playerNicknameProvider.notifier).state = claim.nickname;

    if (ref.read(progressControllerProvider).progress.soundEnabled) {
      unawaited(ref.read(soundServiceProvider).play(GameSound.bonus));
    }
    await ref.read(progressControllerProvider.notifier).completeOnboarding();
    ref.read(telemetryServiceProvider).track('onboarding_complete', {
      'linked': _linkedProvider?.apiName ?? 'none',
    });
  }

  Future<void> _signInWithProvider(AuthProviderType provider) async {
    if (_submitting || _authBusy) return;
    setState(() {
      _authBusy = true;
      _authError = null;
      _validationError = null;
    });

    try {
      final accountSvc = ref.read(cloudAccountServiceProvider);
      final progressCtrl = ref.read(progressControllerProvider.notifier);
      final local = ref.read(progressControllerProvider).progress;
      final res = await accountSvc.linkOrRestoreWithOAuth(provider, local);
      if (!mounted) return;

      if (res.status == CloudAuthActionStatus.cancelled) return;

      if (res.status == CloudAuthActionStatus.restored &&
          res.restoredProgressJson != null) {
        final ok = await progressCtrl.importProgressJson(
          jsonEncode(res.restoredProgressJson!),
        );
        if (!mounted) return;
        if (!ok) {
          setState(() => _authError = 'Yedek verisi okunamadı.');
          return;
        }
        final safeName = (res.restoredNickname ?? '').trim();
        if (safeName.isNotEmpty) {
          ref.read(playerNicknameProvider.notifier).state = safeName;
        }
        if (ref.read(progressControllerProvider).progress.soundEnabled) {
          unawaited(ref.read(soundServiceProvider).play(GameSound.bonus));
        }
        await progressCtrl.completeOnboarding();
        ref.read(telemetryServiceProvider).track('oauth_restore', {
          'provider': provider.apiName,
        });
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              safeName.isEmpty
                  ? 'Yedek başarıyla geri yüklendi.'
                  : 'Hoş geldin, $safeName! Yedeğin geri yüklendi.',
            ),
          ),
        );
        return;
      }

      if (res.status == CloudAuthActionStatus.linked) {
        setState(() => _linkedProvider = provider);
        final trimmed = _nameController.text.trim();
        if (trimmed.length >= 2) {
          final claim =
              await ref.read(cloudSyncServiceProvider).claimNickname(trimmed);
          if (!mounted) return;
          if (!claim.ok && claim.isTaken) {
            setState(() {
              _validationError = claim.message ??
                  'Bu kullanıcı adı başka bir oyuncu tarafından kullanılıyor.';
            });
            return;
          }
          ref.read(playerNicknameProvider.notifier).state = claim.nickname;
          if (ref.read(progressControllerProvider).progress.soundEnabled) {
            unawaited(ref.read(soundServiceProvider).play(GameSound.bonus));
          }
          await progressCtrl.completeOnboarding();
        }
        return;
      }

      setState(() {
        _authError = res.message ?? 'Hesap bağlantısı tamamlanamadı.';
      });
    } finally {
      if (mounted) setState(() => _authBusy = false);
    }
  }

  void _pickSuggestion(String name) {
    _nameController.text = name;
    _nameController.selection = TextSelection.collapsed(offset: name.length);
    if (_validationError != null) {
      setState(() => _validationError = null);
    }
  }

  void _goToPage(int target) {
    _pageController.animateToPage(
      target.clamp(0, _totalPages - 1),
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  void _onSkipOrClose() {
    if (widget.isReplay) {
      Navigator.of(context).pop();
    } else {
      _goToPage(_totalPages - 1);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final slides = buildOnboardingStorySlides(palette);
    final isNicknameStep = !widget.isReplay && _pageIndex == _totalPages - 1;
    final isLastReplaySlide = widget.isReplay && _pageIndex == _totalPages - 1;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 10, 12, 6),
              child: Row(
                children: [
                  _StepDots(
                    count: _totalPages,
                    activeIndex: _pageIndex,
                    palette: palette,
                  ),
                  const Spacer(),
                  if (widget.isReplay || !isNicknameStep)
                    TextButton(
                      key: const Key('onboarding_skip_button'),
                      onPressed: _onSkipOrClose,
                      child: Text(widget.isReplay ? 'Kapat' : 'Atla'),
                    ),
                ],
              ),
            ),
            Expanded(
              child: PageView(
                controller: _pageController,
                onPageChanged: (idx) => setState(() => _pageIndex = idx),
                children: [
                  slides[0],
                  OnboardingQuickPlayStep(
                    onCompleted: () {
                      if (ref
                          .read(progressControllerProvider)
                          .progress
                          .soundEnabled) {
                        unawaited(
                          ref.read(soundServiceProvider).play(GameSound.bonus),
                        );
                      }
                      ref
                          .read(telemetryServiceProvider)
                          .track('ftue_quick_play_complete');
                    },
                  ),
                  slides[2],
                  if (!widget.isReplay)
                    SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(22, 8, 22, 24),
                      child: Builder(
                        builder: (context) {
                          final accountSvc = ref.watch(cloudAccountServiceProvider);
                          return OnboardingAccountStep(
                            controller: _nameController,
                            suggestions: _suggestedNames,
                            validationError: _validationError,
                            submitting: _submitting,
                            authBusy: _authBusy,
                            supportsGoogle: accountSvc
                                .supportsOAuthProvider(AuthProviderType.google),
                            supportsApple: accountSvc
                                .supportsOAuthProvider(AuthProviderType.apple),
                            linkedProvider: _linkedProvider,
                            authError: _authError,
                            onChanged: () {
                              if (_validationError != null || _authError != null) {
                                setState(() {
                                  _validationError = null;
                                  _authError = null;
                                });
                              }
                            },
                            onPickSuggestion: _pickSuggestion,
                            onSubmit: _submit,
                            onSignInProvider: _signInWithProvider,
                            onRestoreTap: () => showRestoreAccountSheet(
                              context,
                              isOnboarding: true,
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
            if (!isNicknameStep)
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 4, 22, 18),
                child: Row(
                  children: [
                    if (_pageIndex > 0) ...[
                      IconButton.outlined(
                        onPressed: () => _goToPage(_pageIndex - 1),
                        icon: const Icon(Icons.arrow_back_rounded),
                        tooltip: 'Geri',
                      ),
                      const SizedBox(width: 10),
                    ],
                    Expanded(
                      child: TactileGameButton(
                        key: const Key('onboarding_next_button'),
                        expanded: true,
                        color: palette.accent,
                        icon: isLastReplaySlide
                            ? Icons.map_rounded
                            : Icons.arrow_forward_rounded,
                        label: isLastReplaySlide ? 'Haritaya Dön' : 'Devam Et',
                        onPressed: isLastReplaySlide
                            ? () => Navigator.of(context).pop()
                            : () => _goToPage(_pageIndex + 1),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _StepDots extends StatelessWidget {
  const _StepDots({
    required this.count,
    required this.activeIndex,
    required this.palette,
  });

  final int count;
  final int activeIndex;
  final AppPalette palette;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < count; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            margin: const EdgeInsets.only(right: 6),
            width: i == activeIndex ? 22 : 8,
            height: 8,
            decoration: BoxDecoration(
              color: i == activeIndex ? palette.accent : palette.border,
              borderRadius: BorderRadius.circular(999),
            ),
          ),
      ],
    );
  }
}
