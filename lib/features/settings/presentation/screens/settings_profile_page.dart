import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/session/session_providers.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../providers/settings_provider.dart';
import '../widgets/settings_avatar_and_modals.dart';
import '../widgets/settings_ios_list_kit.dart';
import 'settings_cloud_backup_page.dart';

/// Tam sayfa Profil & Çoklu Oturum ayarları ekranı.
class SettingsProfilePage extends ConsumerStatefulWidget {
  const SettingsProfilePage({super.key});

  @override
  ConsumerState<SettingsProfilePage> createState() =>
      _SettingsProfilePageState();
}

class _SettingsProfilePageState extends ConsumerState<SettingsProfilePage> {
  late final TextEditingController _userNameController;

  @override
  void initState() {
    super.initState();
    final name = ref.read(userSettingsProvider).userDisplayName;
    _userNameController = TextEditingController(text: name);
  }

  @override
  void dispose() {
    _userNameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final profileImage = ref.watch(
      userSettingsProvider.select((s) => s.userProfileImage),
    );
    final activeSession = ref.watch(activeSessionProvider);
    final sessionCount = ref.watch(sessionListProvider.select((s) => s.length));
    final notifier = ref.read(userSettingsProvider.notifier);

    return SettingsDetailScaffold(
      title: l10n.settingsProfileSection,
      children: [
        SettingsSectionLabel(title: l10n.translate('Settings_ProfileName')),
        _ProfileIdentityCard(
          profileImage: profileImage,
          controller: _userNameController,
          colors: colors,
          l10n: l10n,
          onAvatarTap: () =>
              showSettingsAvatarSelectionSheet(context, ref, colors),
          onSaveName: () {
            notifier.setUserDisplayName(_userNameController.text);
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(l10n.commonSuccess)),
            );
          },
          onSubmitName: notifier.setUserDisplayName,
        ),
        SettingsSectionLabel(
          title: l10n.isTurkish ? 'Hesaplar & Yedekleme' : 'Accounts & Backup',
        ),
        SettingsGroupedCard(
          children: [
            SettingsNavigationTile(
              icon: Icons.people_alt_rounded,
              iconBgColor: const Color(0xFF0A84FF),
              title: l10n.isTurkish
                  ? 'Çoklu Oturum ve Hesaplar'
                  : 'Multi-Session & Accounts',
              subtitle:
                  'Aktif: ${activeSession.displayName} ($sessionCount Profil Kayıtlı)',
              onTap: () => context.push('/sessions'),
            ),
            SettingsNavigationTile(
              icon: Icons.cloud_sync_rounded,
              iconBgColor: const Color(0xFF34C759),
              title: l10n.settingsGoogleCloudAccount,
              subtitle: l10n.isTurkish
                  ? 'Google Drive eşitleme ve yerel yedek (.zikirback)'
                  : 'Google Drive sync and local backup',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const SettingsCloudBackupPage(),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _ProfileIdentityCard extends StatelessWidget {
  final String profileImage;
  final TextEditingController controller;
  final AppThemeColors colors;
  final AppLocalizations l10n;
  final VoidCallback onAvatarTap;
  final VoidCallback onSaveName;
  final ValueChanged<String> onSubmitName;

  const _ProfileIdentityCard({
    required this.profileImage,
    required this.controller,
    required this.colors,
    required this.l10n,
    required this.onAvatarTap,
    required this.onSaveName,
    required this.onSubmitName,
  });

  @override
  Widget build(BuildContext context) {
    return SettingsGroupedCard(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            GestureDetector(
              onTap: onAvatarTap,
              child: Stack(
                children: [
                  Container(
                    width: 66,
                    height: 66,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: colors.accent, width: 2),
                    ),
                    child: ClipOval(
                      child: SettingsAvatarImage(imagePath: profileImage),
                    ),
                  ),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        color: colors.accent,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 1.5),
                      ),
                      child: const Icon(Icons.edit, size: 11, color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.translate('Settings_ProfileName').toUpperCase(),
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.bold,
                      color: colors.secondaryTextAlt,
                    ),
                  ),
                  const SizedBox(height: 6),
                  _ProfileNameInput(
                    controller: controller,
                    colors: colors,
                    hint: l10n.settingsProfileNamePlaceholder,
                    onSave: onSaveName,
                    onSubmit: onSubmitName,
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _ProfileNameInput extends StatelessWidget {
  final TextEditingController controller;
  final AppThemeColors colors;
  final String hint;
  final VoidCallback onSave;
  final ValueChanged<String> onSubmit;

  const _ProfileNameInput({
    required this.controller,
    required this.colors,
    required this.hint,
    required this.onSave,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 42,
      decoration: BoxDecoration(
        color: colors.cardBackgroundAlt,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.borderStroke),
      ),
      child: TextField(
        controller: controller,
        style: TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.bold,
          color: colors.primaryText,
        ),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(fontSize: 13, color: colors.secondaryTextAlt),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          border: InputBorder.none,
          suffixIcon: IconButton(
            icon: Icon(Icons.check_rounded, size: 18, color: colors.accent),
            onPressed: onSave,
          ),
        ),
        onSubmitted: onSubmit,
      ),
    );
  }
}
