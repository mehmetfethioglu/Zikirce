import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/core_providers.dart';
import '../../../../core/services/sound_service.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/tactile_game_button.dart';
import '../../../progress/state/progress_controller.dart';
import '../../../stats/presentation/widgets/cloud_recovery_sheets.dart';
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
    if (_submitting) return;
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
    });

    final cloudSync = ref.read(cloudSyncServiceProvider);
    final updated = await cloudSync.updateNickname(trimmed);
    ref.read(playerNicknameProvider.notifier).state = updated.nickname;

    if (ref.read(progressControllerProvider).progress.soundEnabled) {
      unawaited(ref.read(soundServiceProvider).play(GameSound.bonus));
    }
    await ref.read(progressControllerProvider.notifier).completeOnboarding();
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
                  ...slides,
                  if (!widget.isReplay)
                    SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(22, 8, 22, 24),
                      child: _NicknameFormCard(
                        controller: _nameController,
                        suggestions: _suggestedNames,
                        validationError: _validationError,
                        submitting: _submitting,
                        onChanged: () {
                          if (_validationError != null) {
                            setState(() => _validationError = null);
                          }
                        },
                        onPickSuggestion: _pickSuggestion,
                        onSubmit: _submit,
                        onRestoreTap: () =>
                            showRestoreAccountSheet(context, isOnboarding: true),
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

class _NicknameFormCard extends StatelessWidget {
  const _NicknameFormCard({
    required this.controller,
    required this.suggestions,
    required this.validationError,
    required this.submitting,
    required this.onChanged,
    required this.onPickSuggestion,
    required this.onSubmit,
    required this.onRestoreTap,
  });

  final TextEditingController controller;
  final List<String> suggestions;
  final String? validationError;
  final bool submitting;
  final VoidCallback onChanged;
  final void Function(String name) onPickSuggestion;
  final VoidCallback onSubmit;
  final VoidCallback onRestoreTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Center(child: HalilGreetingBadge()),
        const SizedBox(height: 14),
        Text('Oyuncu Adını Belirle', style: theme.textTheme.headlineMedium),
        const SizedBox(height: 6),
        Text(
          'Günlük sıralamada ve profilinde bu adla görüneceksin.',
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: 16),
        TextField(
          controller: controller,
          maxLength: 24,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => onSubmit(),
          onChanged: (_) => onChanged(),
          decoration: InputDecoration(
            hintText: 'Örn. KelamUstası',
            prefixIcon: Icon(Icons.person_outline_rounded, color: palette.accent),
            errorText: validationError,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final name in suggestions)
              _SuggestionPill(
                label: name,
                palette: palette,
                onTap: () => onPickSuggestion(name),
              ),
          ],
        ),
        const SizedBox(height: 22),
        TactileGameButton(
          expanded: true,
          color: palette.accent,
          icon: Icons.play_arrow_rounded,
          label: submitting ? 'Hazırlanıyor...' : 'Oyuna Başla',
          onPressed: submitting ? null : onSubmit,
        ),
        const SizedBox(height: 10),
        TextButton(
          onPressed: submitting ? null : onRestoreTap,
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.restore_rounded, size: 19),
              SizedBox(width: 6),
              Flexible(
                child: Text(
                  'Daha önce oynadın mı? Yedeği Geri Yükle',
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SuggestionPill extends StatelessWidget {
  const _SuggestionPill({
    required this.label,
    required this.palette,
    required this.onTap,
  });

  final String label;
  final AppPalette palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: palette.surfaceMuted,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: palette.border, width: 1.3),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: palette.ink,
          ),
        ),
      ),
    );
  }
}
