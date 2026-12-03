import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/tactile_game_button.dart';
import '../../../../data/models/cloud_models.dart';
import 'onboarding_story_pages.dart';

/// İlk açılışta oyuncu adı belirleme ve Google/Apple ile oturum açıp yedek
/// geri yükleme adımı.
class OnboardingAccountStep extends StatelessWidget {
  const OnboardingAccountStep({
    super.key,
    required this.controller,
    required this.suggestions,
    required this.validationError,
    required this.submitting,
    required this.authBusy,
    required this.supportsGoogle,
    required this.supportsApple,
    required this.linkedProvider,
    required this.authError,
    required this.onChanged,
    required this.onPickSuggestion,
    required this.onSubmit,
    required this.onSignInProvider,
    required this.onRestoreTap,
  });

  final TextEditingController controller;
  final List<String> suggestions;
  final String? validationError;
  final bool submitting;
  final bool authBusy;
  final bool supportsGoogle;
  final bool supportsApple;
  final AuthProviderType? linkedProvider;
  final String? authError;
  final VoidCallback onChanged;
  final void Function(String name) onPickSuggestion;
  final VoidCallback onSubmit;
  final void Function(AuthProviderType provider) onSignInProvider;
  final VoidCallback onRestoreTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final theme = Theme.of(context);
    final busy = submitting || authBusy;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Center(child: HalilGreetingBadge()),
        const SizedBox(height: 12),
        Text('Oyuncu Adını Belirle', style: theme.textTheme.headlineMedium),
        const SizedBox(height: 4),
        Text(
          'Günlük sıralamada ve profilinde bu adla görüneceksin.',
          style: theme.textTheme.bodyMedium,
        ),
        if (linkedProvider != null) ...[
          const SizedBox(height: 10),
          _LinkedProviderBanner(provider: linkedProvider!, palette: palette),
        ],
        const SizedBox(height: 14),
        TextField(
          controller: controller,
          maxLength: 24,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => onSubmit(),
          onChanged: (_) => onChanged(),
          decoration: InputDecoration(
            hintText: 'Örn. KelamUstası',
            prefixIcon:
                Icon(Icons.person_outline_rounded, color: palette.accent),
            errorText: validationError,
          ),
        ),
        const SizedBox(height: 6),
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
        const SizedBox(height: 18),
        TactileGameButton(
          expanded: true,
          color: palette.accent,
          icon: Icons.play_arrow_rounded,
          label: submitting ? 'Hazırlanıyor...' : 'Oyuna Başla',
          onPressed: busy ? null : onSubmit,
        ),
        if (supportsGoogle || supportsApple) ...[
          const SizedBox(height: 16),
          _OAuthSectionDivider(palette: palette),
          const SizedBox(height: 10),
          if (supportsGoogle)
            _OAuthProviderButton(
              key: const Key('onboarding_google_signin_button'),
              label: authBusy ? 'Bağlanıyor...' : 'Google ile Devam Et',
              icon: Icons.g_mobiledata_rounded,
              palette: palette,
              enabled: !busy,
              onPressed: () => onSignInProvider(AuthProviderType.google),
            ),
          if (supportsGoogle && supportsApple) const SizedBox(height: 8),
          if (supportsApple)
            _OAuthProviderButton(
              key: const Key('onboarding_apple_signin_button'),
              label: authBusy ? 'Bağlanıyor...' : 'Apple ile Devam Et',
              icon: Icons.apple_rounded,
              palette: palette,
              enabled: !busy,
              onPressed: () => onSignInProvider(AuthProviderType.apple),
            ),
          if (authError != null) ...[
            const SizedBox(height: 8),
            Text(
              authError!,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: palette.danger,
              ),
            ),
          ],
        ],
        const SizedBox(height: 8),
        TextButton(
          onPressed: busy ? null : onRestoreTap,
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.restore_rounded, size: 18),
              SizedBox(width: 6),
              Flexible(
                child: Text(
                  'Kurtarma Kodu / JSON ile Geri Yükle',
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

class _LinkedProviderBanner extends StatelessWidget {
  const _LinkedProviderBanner({
    required this.provider,
    required this.palette,
  });

  final AuthProviderType provider;
  final AppPalette palette;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: palette.accentSoft,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: palette.accent.withValues(alpha: 0.45)),
      ),
      child: Row(
        children: [
          Icon(Icons.verified_user_rounded, size: 18, color: palette.accent),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '${provider.displayLabel} hesabı bağlandı ✓',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
                color: palette.accent,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OAuthSectionDivider extends StatelessWidget {
  const _OAuthSectionDivider({required this.palette});

  final AppPalette palette;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(child: Divider(color: palette.border)),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Text(
                'veya hesabınla devam et',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: palette.inkMuted,
                ),
              ),
            ),
            Expanded(child: Divider(color: palette.border)),
          ],
        ),
        const SizedBox(height: 3),
        Text(
          'Varsa bulut yedeğin otomatik yüklenir',
          style: TextStyle(fontSize: 11, color: palette.inkMuted),
        ),
      ],
    );
  }
}

class _OAuthProviderButton extends StatelessWidget {
  const _OAuthProviderButton({
    super.key,
    required this.label,
    required this.icon,
    required this.palette,
    required this.enabled,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final AppPalette palette;
  final bool enabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: enabled ? onPressed : null,
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        backgroundColor: palette.surface,
        foregroundColor: palette.ink,
        side: BorderSide(color: palette.inkOutline, width: 1.4),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      icon: Icon(icon, size: 22),
      label: Text(
        label,
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
      ),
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
