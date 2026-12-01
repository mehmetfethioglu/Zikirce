import 'package:flutter/material.dart';

import '../../../../core/localization/app_localizations.dart';
import '../widgets/settings_ios_list_kit.dart';
import '../widgets/settings_sound_section.dart';

/// Tam sayfa Ses & Titreşim ayarları ekranı.
class SettingsSoundPage extends StatelessWidget {
  const SettingsSoundPage({super.key});

  @override
  Widget build(BuildContext context) {
    return SettingsDetailScaffold(
      title: context.l10n.settingsSoundSettingsSection,
      children: const [
        SettingsSoundSection(),
      ],
    );
  }
}
