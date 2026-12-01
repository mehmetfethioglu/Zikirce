import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/providers/tv_mode_provider.dart';
import '../../../../core/services/haptic_service.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../../tv/presentation/widgets/tv_cast_sheet.dart';
import '../../../tv/providers/tv_cast_provider.dart';
import '../widgets/settings_ios_list_kit.dart';

/// Tam sayfa Zikirce TV, Akıllı TV Yansıtma & Rahle Modu ayarları ekranı.
class SettingsTvModePage extends ConsumerWidget {
  const SettingsTvModePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final colors = context.colors;
    final isTvEnabled = ref.watch(isTvModeProvider);
    final castSlice = ref.watch(
      tvCastProvider.select(
        (s) => (s.isSupported, s.isVisualMirroring, s.deviceName),
      ),
    );
    final isCastSupported = !TvModeService.isHardwareTv && castSlice.$1;

    return SettingsDetailScaffold(
      title: l10n.isTurkish ? 'Zikirce TV & Rahle' : 'Zikirce TV & Lectern',
      children: [
        SettingsSectionLabel(
          title: l10n.isTurkish ? 'Büyük Ekran Deneyimi' : 'Big Screen Experience',
        ),
        SettingsGroupedCard(
          children: [
            SettingsSwitchTile(
              icon: Icons.tv_rounded,
              iconBgColor: const Color(0xFF0A84FF),
              title: l10n.isTurkish
                  ? '📺 Zikirce TV Modu (Kumanda, Yansıtma & Rahle)'
                  : '📺 Zikirce TV Mode (Remote, Cast & Lectern)',
              subtitle: l10n.isTurkish
                  ? 'Android TV cihazlarda otomatik açılır. Telefon/tabletten açtığınızda akıllı TV’lere yansıtıp Rahle & Mukabele görünümünü kullanabilirsiniz.'
                  : 'Auto-enabled on Android TV. Cast to smart TVs for full-screen lectern and recitation mode.',
              value: isTvEnabled,
              onChanged: (val) async {
                if (val && !TvModeService.isHardwareTv) {
                  ref.read(tvCastProvider.notifier).requestAutoPromptOnTvEntry();
                }
                await ref.read(isTvModeProvider.notifier).setTvMode(val);
                if (val && context.mounted) context.go('/');
              },
            ),
            if (isCastSupported)
              _TvCastRowTile(
                isTvEnabled: isTvEnabled,
                isCastConnected: castSlice.$2,
                deviceName: castSlice.$3,
                colors: colors,
                l10n: l10n,
                onTap: () async {
                  HapticService.tapClick();
                  if (!isTvEnabled) {
                    ref.read(tvCastProvider.notifier).requestAutoPromptOnTvEntry();
                    await ref.read(isTvModeProvider.notifier).setTvMode(true);
                    if (context.mounted) context.go('/');
                  } else {
                    await TvCastSheet.show(context);
                  }
                },
              ),
          ],
        ),
      ],
    );
  }
}

class _TvCastRowTile extends StatelessWidget {
  final bool isTvEnabled;
  final bool isCastConnected;
  final String? deviceName;
  final AppThemeColors colors;
  final AppLocalizations l10n;
  final VoidCallback onTap;

  const _TvCastRowTile({
    required this.isTvEnabled,
    required this.isCastConnected,
    required this.deviceName,
    required this.colors,
    required this.l10n,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SettingsNavigationTile(
      key: const Key('settings_tv_cast_action'),
      icon: isCastConnected ? Icons.cast_connected_rounded : Icons.cast_rounded,
      iconBgColor: const Color(0xFF5E5CE6),
      title: isCastConnected
          ? (l10n.isTurkish
              ? "TV'ye Bağlı • ${deviceName ?? 'Harici Ekran'}"
              : 'Connected to TV • ${deviceName ?? 'External Display'}')
          : (l10n.isTurkish
              ? "TV'ye Yansıt (Büyük Ekran)"
              : 'Cast to TV (Big Screen)'),
      subtitle: l10n.isTurkish
          ? 'Samsung, LG, Apple TV, Miracast & AirPlay ile büyük ekrana yansıt'
          : 'Mirror to big screen with Samsung, LG, Apple TV, Miracast & AirPlay',
      trailingText: l10n.isTurkish ? 'Yansıt' : 'Cast',
      onTap: onTap,
    );
  }
}
