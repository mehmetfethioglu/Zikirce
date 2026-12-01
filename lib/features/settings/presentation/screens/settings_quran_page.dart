import 'package:flutter/material.dart';

import '../../../../core/localization/app_localizations.dart';
import '../widgets/settings_ios_list_kit.dart';
import '../widgets/settings_quran_audio_card.dart';
import '../widgets/settings_quran_typography_card.dart';

/// Tam sayfa Kur'an Hat, Tipografi, Kelime Takip & Ses Ayarları ekranı.
class SettingsQuranPage extends StatelessWidget {
  const SettingsQuranPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return SettingsDetailScaffold(
      title: l10n.settingsKuranSection,
      children: [
        SettingsSectionLabel(
          title: l10n.isTurkish ? 'Hat, Tema & Tipografi' : 'Script, Theme & Typography',
        ),
        const SettingsQuranTypographyCard(),
        SettingsSectionLabel(
          title: l10n.isTurkish ? 'Kelime Takip & Kıraat Sesleri' : 'Word Tracking & Recitation Audio',
        ),
        const SettingsQuranAudioCard(),
      ],
    );
  }
}
