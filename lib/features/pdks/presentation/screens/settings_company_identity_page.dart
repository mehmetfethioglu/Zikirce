import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/guide/hasibu_user_guide_models.dart';
import '../../domain/pdks_models.dart';
import '../providers/pdks_providers.dart';
import '../widgets/employee_profile_avatar.dart';
import '../widgets/hasibu_full_page_scaffold.dart';
import '../widgets/hasibu_theme_palette.dart';
import '../widgets/hasibu_user_guide_widgets.dart';
import 'hasibu_release_notes_dialog.dart';
import 'pdks_operational_dialogs.dart';

/// 1. Görünüm & Tema detay sayfası.
class AppearanceSettingsPage extends StatelessWidget {
  const AppearanceSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final pal = HasibuPalette.of(context);
    return HasibuFullPageScaffold(
      maxWidth: 780,
      guideTopicId: HasibuGuideTopicId.settingsAppearance,
      title: const Text(
        'Görünüm & Tema',
        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: pal.card,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: pal.border),
            ),
            child: const UserThemeSelectorBar(),
          ),
        ],
      ),
    );
  }
}

/// 2. Kurumsal Kimlik & Senkronizasyon detay sayfası.
class CompanyIdentitySettingsPage extends ConsumerStatefulWidget {
  const CompanyIdentitySettingsPage({super.key});

  @override
  ConsumerState<CompanyIdentitySettingsPage> createState() =>
      _CompanyIdentitySettingsPageState();
}

class _CompanyIdentitySettingsPageState
    extends ConsumerState<CompanyIdentitySettingsPage> {
  late final TextEditingController _companyNameCtrl;
  late final TextEditingController _pollMinutesCtrl;

  @override
  void initState() {
    super.initState();
    final settings = ref.read(pdksDashboardProvider).companySettings;
    _companyNameCtrl = TextEditingController(text: settings.companyName);
    _pollMinutesCtrl =
        TextEditingController(text: settings.autoPollMinutes.toString());
  }

  @override
  void dispose() {
    _companyNameCtrl.dispose();
    _pollMinutesCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final settings = ref.read(pdksDashboardProvider).companySettings;
    final mins = int.tryParse(_pollMinutesCtrl.text.trim()) ?? 5;
    await ref.read(pdksDashboardProvider.notifier).updateCompanySettings(
          settings.copyWith(
            companyName: _companyNameCtrl.text.trim(),
            autoPollMinutes: mins.clamp(1, 1440),
          ),
        );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Kurumsal kimlik ayarları kaydedildi.')),
      );
    }
  }

  Future<void> _openLogoPicker() async {
    await showCompanyLogoDialog(context, ref);
    if (!mounted) return;
    final updatedName =
        ref.read(pdksDashboardProvider).companySettings.companyName;
    if (_companyNameCtrl.text != updatedName) {
      _companyNameCtrl.text = updatedName;
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(
      pdksDashboardProvider.select((s) => s.companySettings),
    );
    final pal = HasibuPalette.of(context);

    return HasibuFullPageScaffold(
      maxWidth: 780,
      guideTopicId: HasibuGuideTopicId.settingsCompany,
      title: const Text(
        'Kurumsal Kimlik & Senkronizasyon',
        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
      ),
      bottomBar: Wrap(
        spacing: 8,
        runSpacing: 8,
        alignment: WrapAlignment.end,
        children: [
          FilledButton.icon(
            onPressed: _save,
            icon: const Icon(Icons.save_rounded, size: 17),
            label: const Text('Kaydet'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: pal.card,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: pal.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _CompanyLogoCard(settings: settings, onPickLogo: _openLogoPicker),
                const SizedBox(height: 14),
                TextField(
                  controller: _companyNameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Şirket / İşletme Adı',
                    prefixIcon: Icon(Icons.apartment_rounded),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _pollMinutesCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Otomatik Terminal Çekim Aralığı (Dk)',
                    prefixIcon: Icon(Icons.timer_outlined),
                  ),
                ),
                const SizedBox(height: 8),
                Material(
                  type: MaterialType.transparency,
                  child: SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      'Otomatik Terminal Çekimi',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13.5,
                        color: pal.textPrimary,
                      ),
                    ),
                    value: settings.autoPollEnabled,
                    onChanged: (val) => ref
                        .read(pdksDashboardProvider.notifier)
                        .toggleAutoPoll(val),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CompanyLogoCard extends StatelessWidget {
  final CompanySettings settings;
  final VoidCallback onPickLogo;

  const _CompanyLogoCard({
    required this.settings,
    required this.onPickLogo,
  });

  @override
  Widget build(BuildContext context) {
    final pal = HasibuPalette.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: pal.subtle,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: pal.border),
      ),
      child: Wrap(
        spacing: 14,
        runSpacing: 10,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              CompanyLogoBadge(
                settings: settings,
                size: 48,
                borderRadius: 12,
                onTap: onPickLogo,
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Şirket Logosu & Amblem',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13.5,
                      color: pal.textPrimary,
                    ),
                  ),
                  Text(
                    'Giriş ekranı ve portalda görünür.',
                    style: TextStyle(fontSize: 12, color: pal.textSecondary),
                  ),
                ],
              ),
            ],
          ),
          OutlinedButton.icon(
            key: const ValueKey('settings_company_logo_button'),
            onPressed: onPickLogo,
            icon: const Icon(Icons.image_outlined, size: 17),
            label: const Text('Logoyu Değiştir'),
          ),
        ],
      ),
    );
  }
}

/// 6. Uygulama & Sürüm Bilgisi detay sayfası.
class AboutReleaseSettingsPage extends StatelessWidget {
  const AboutReleaseSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return HasibuFullPageScaffold(
      maxWidth: 760,
      guideTopicId: HasibuGuideTopicId.settingsAbout,
      title: const Text(
        'Uygulama & Sürüm Bilgisi',
        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: const [
          HasibuUserGuideQuickCard(),
          SizedBox(height: 12),
          HasibuReleaseNotesQuickCard(),
        ],
      ),
    );
  }
}
