import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/core_providers.dart';
import '../../../../core/services/sound_service.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/game_ui_primitives.dart';
import '../../../../core/widgets/tactile_game_button.dart';
import '../../../progress/state/progress_controller.dart';
import '../../../stats/presentation/widgets/cloud_recovery_sheets.dart';

class WelcomeOnboardingScreen extends ConsumerStatefulWidget {
  const WelcomeOnboardingScreen({super.key});

  @override
  ConsumerState<WelcomeOnboardingScreen> createState() =>
      _WelcomeOnboardingScreenState();
}

class _WelcomeOnboardingScreenState
    extends ConsumerState<WelcomeOnboardingScreen> {
  static const List<String> _suggestedNames = ['Kâtip', 'Seyyah', 'Ehl-i Dil'];

  late final TextEditingController _nameController;
  String? _validationError;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    final current = ref.read(cloudSyncServiceProvider).identity.nickname;
    final prefill =
        current.startsWith('Okur #') || current == 'Okur' ? '' : current;
    _nameController = TextEditingController(text: prefill);
  }

  @override
  void dispose() {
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          const _OnboardingArenaHero(),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(22, 20, 22, 24),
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
          ),
        ],
      ),
    );
  }
}

class _OnboardingArenaHero extends StatelessWidget {
  const _OnboardingArenaHero();

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return CurvedArenaHeader(
      padding: const EdgeInsets.fromLTRB(22, 18, 22, 34),
      child: Column(
        children: [
          Center(
            child: Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: palette.inkOutline, width: 2.0),
                boxShadow: [
                  BoxShadow(
                    color: palette.inkOutline.withValues(alpha: 0.28),
                    offset: const Offset(0, 4),
                    blurRadius: 0,
                  ),
                ],
              ),
              clipBehavior: Clip.antiAlias,
              child: Image.asset('assets/icon/app_icon.png', fit: BoxFit.cover),
            ),
          ),
          const SizedBox(height: 16),
          const CuhelaTileLogo(tileSize: 34),
          const SizedBox(height: 12),
          Text(
            'Kelime avla, vecizeleri keşfet, sıralamada yüksel!',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: palette.inkOutline.withValues(alpha: 0.88),
            ),
          ),
        ],
      ),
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
        TextButton.icon(
          onPressed: submitting ? null : onRestoreTap,
          icon: const Icon(Icons.restore_rounded, size: 19),
          label: const Text('Daha önce oynadın mı? Yedeği Geri Yükle'),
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
