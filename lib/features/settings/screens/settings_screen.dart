import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/l10n/tahrir_localizations.dart';
import '../widgets/settings_appearance_card.dart';
import '../widgets/settings_goals_and_backup_cards.dart';
import '../widgets/settings_ocr_card.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = TahrirLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(
          l10n.navSettings,
          style: GoogleFonts.literata(fontWeight: FontWeight.w800),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: const [
          _SettingsSectionHeader(title: 'OKUMA VE GÖRÜNÜM'),
          SettingsAppearanceCard(),
          SizedBox(height: 20),
          _SettingsSectionHeader(title: 'HEDEFLER VE HATIRLATICILAR'),
          SettingsGoalsCard(),
          SizedBox(height: 20),
          _SettingsSectionHeader(title: 'ÇEVRİMDIŞI AI OCR MOTORU'),
          SettingsOcrCard(),
          SizedBox(height: 20),
          _SettingsSectionHeader(title: 'VERİ VE YEDEKLEME'),
          SettingsBackupCard(),
          SizedBox(height: 20),
          _SettingsSectionHeader(title: 'ARAÇLAR VE UYGULAMA'),
          SettingsAboutCard(),
        ],
      ),
    );
  }
}

class _SettingsSectionHeader extends StatelessWidget {
  final String title;

  const _SettingsSectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        title,
        style: GoogleFonts.inter(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.1,
          color: theme.colorScheme.primary,
        ),
      ),
    );
  }
}
