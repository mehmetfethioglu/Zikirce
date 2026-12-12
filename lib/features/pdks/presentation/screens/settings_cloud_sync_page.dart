import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/guide/hasibu_user_guide_models.dart';
import '../providers/pdks_providers.dart';
import '../widgets/employee_profile_avatar.dart';
import '../widgets/hasibu_full_page_scaffold.dart';
import '../widgets/hasibu_theme_palette.dart';
import 'cloud_backup_center_dialog.dart';
import 'pdks_operational_dialogs.dart';

/// 4. Bulut Yedekleme & Google Drive detay sayfası.
class CloudSyncSettingsPage extends ConsumerStatefulWidget {
  const CloudSyncSettingsPage({super.key});

  @override
  ConsumerState<CloudSyncSettingsPage> createState() =>
      _CloudSyncSettingsPageState();
}

class _CloudSyncSettingsPageState extends ConsumerState<CloudSyncSettingsPage> {
  late final TextEditingController _gmailCtrl;
  late final TextEditingController _driveFolderCtrl;

  @override
  void initState() {
    super.initState();
    final settings = ref.read(pdksDashboardProvider).companySettings;
    _gmailCtrl = TextEditingController(text: settings.syncGmailAccount);
    _driveFolderCtrl = TextEditingController(text: settings.syncFolderPath);
  }

  @override
  void dispose() {
    _gmailCtrl.dispose();
    _driveFolderCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveCloudSettings() async {
    final settings = ref.read(pdksDashboardProvider).companySettings;
    final rawGmail = _gmailCtrl.text.trim();
    final cleanGmail = rawGmail.isNotEmpty && !rawGmail.contains('@')
        ? '$rawGmail@gmail.com'
        : rawGmail;
    _gmailCtrl.text = cleanGmail;
    await ref.read(pdksDashboardProvider.notifier).updateCompanySettings(
          settings.copyWith(
            syncGmailAccount: cleanGmail,
            syncFolderPath: _driveFolderCtrl.text.trim(),
          ),
        );
    final syncRes =
        await ref.read(pdksDashboardProvider.notifier).saveGmailSyncAccount(
              gmailAccount: cleanGmail,
              syncFolderPath: _driveFolderCtrl.text.trim(),
            );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            syncRes.isTrulySynced
                ? '✓ Google Bulut/Drive bağlantısı doğrulandı.'
                : 'Ayarlar kaydedildi. Bulut eşitlemesi için OAuth 2.0 veya Drive klasörü gerekir.',
          ),
        ),
      );
    }
  }

  Future<void> _openSyncCenter() async {
    await showGmailDriveSyncDialog(context, ref);
    final updated = ref.read(pdksDashboardProvider).companySettings;
    if (mounted) {
      setState(() {
        _gmailCtrl.text = updated.syncGmailAccount;
        _driveFolderCtrl.text = updated.syncFolderPath;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isTrulySynced = ref.watch(
      pdksDashboardProvider.select((s) => s.syncStatus.isTrulySynced),
    );

    return HasibuFullPageScaffold(
      maxWidth: 820,
      guideTopicId: HasibuGuideTopicId.settingsCloud,
      title: const Text(
        'Bulut Yedekleme & Google Drive',
        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
      ),
      bottomBar: Wrap(
        spacing: 8,
        runSpacing: 8,
        alignment: WrapAlignment.end,
        children: [
          FilledButton.icon(
            onPressed: _saveCloudSettings,
            icon: const Icon(Icons.save_rounded, size: 17),
            label: const Text('Kaydet'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _CloudSyncFormCard(
            gmailCtrl: _gmailCtrl,
            driveFolderCtrl: _driveFolderCtrl,
            isTrulySynced: isTrulySynced,
            onOpenSyncCenter: _openSyncCenter,
          ),
        ],
      ),
    );
  }
}

class _CloudSyncFormCard extends StatelessWidget {
  final TextEditingController gmailCtrl;
  final TextEditingController driveFolderCtrl;
  final bool isTrulySynced;
  final VoidCallback onOpenSyncCenter;

  const _CloudSyncFormCard({
    required this.gmailCtrl,
    required this.driveFolderCtrl,
    required this.isTrulySynced,
    required this.onOpenSyncCenter,
  });

  @override
  Widget build(BuildContext context) {
    final pal = HasibuPalette.of(context);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: pal.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: pal.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: 260,
                child: TextField(
                  controller: gmailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Gmail Adresi',
                    hintText: 'isletme@gmail.com',
                    prefixIcon: Icon(Icons.alternate_email_rounded),
                  ),
                ),
              ),
              SizedBox(
                width: 280,
                child: TextField(
                  controller: driveFolderCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Drive Klasör Yolu (İsteğe Bağlı)',
                    hintText: r"G:\Drive'ım\Hasibu\CloudSync",
                    prefixIcon: Icon(Icons.folder_shared_outlined),
                  ),
                ),
              ),
              FilledButton.tonalIcon(
                key: const ValueKey('gmail_sync_setup_button'),
                onPressed: onOpenSyncCenter,
                icon: const Icon(Icons.cloud_sync_rounded, size: 17),
                label: Text(
                  isTrulySynced
                      ? 'OAuth / Drive Merkezi (Bağlı)'
                      : 'Google OAuth & Drive Merkezi',
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          CloudBackupQuickCard(
            onPickFolder: EmployeeProfileAvatar.pickFolderFromDesktop,
            onOpenCenter: onOpenSyncCenter,
          ),
        ],
      ),
    );
  }
}
