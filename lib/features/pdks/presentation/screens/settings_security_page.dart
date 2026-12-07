import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/guide/hasibu_user_guide_models.dart';
import '../../../../core/security/hasibu_security_service.dart';
import '../../domain/pdks_models.dart';
import '../providers/pdks_providers.dart';
import '../widgets/hasibu_full_page_scaffold.dart';
import '../widgets/hasibu_theme_palette.dart';
import 'app_users_management_card.dart';

/// 3. Güvenlik & Yetkili Kullanıcılar detay sayfası.
class SecuritySettingsPage extends ConsumerStatefulWidget {
  const SecuritySettingsPage({super.key});

  @override
  ConsumerState<SecuritySettingsPage> createState() =>
      _SecuritySettingsPageState();
}

class _SecuritySettingsPageState extends ConsumerState<SecuritySettingsPage> {
  late final TextEditingController _adminUserCtrl;
  late final TextEditingController _adminPassCtrl;
  late final TextEditingController _empPinCtrl;

  @override
  void initState() {
    super.initState();
    final settings = ref.read(pdksDashboardProvider).companySettings;
    _adminUserCtrl = TextEditingController(text: settings.adminUsername);
    _adminPassCtrl = TextEditingController(
      text: HasibuSecurityService.isPasswordHashed(settings.adminPassword)
          ? ''
          : settings.adminPassword,
    );
    _empPinCtrl = TextEditingController(text: settings.defaultEmployeePin);
  }

  @override
  void dispose() {
    _adminUserCtrl.dispose();
    _adminPassCtrl.dispose();
    _empPinCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveSecurity() async {
    final settings = ref.read(pdksDashboardProvider).companySettings;
    final typedAdminPass = _adminPassCtrl.text.trim();
    final shouldUpdateAdminPass = typedAdminPass.isNotEmpty &&
        !HasibuSecurityService.verifyPassword(
          typedAdminPass,
          settings.adminPassword,
        );
    final nextAdminPass = shouldUpdateAdminPass
        ? HasibuSecurityService.hashPassword(typedAdminPass)
        : settings.adminPassword;
    final nextAdminUpdated = settings.adminPasswordUpdated ||
        shouldUpdateAdminPass ||
        !HasibuSecurityService.verifyPassword(
          CompanySettings.defaultAdminPassword,
          nextAdminPass,
        );
    await ref.read(pdksDashboardProvider.notifier).updateCompanySettings(
          settings.copyWith(
            adminUsername: _adminUserCtrl.text.trim(),
            adminPassword: nextAdminPass,
            adminPasswordUpdated: nextAdminUpdated,
            defaultEmployeePin: _empPinCtrl.text.trim(),
          ),
        );
    if (shouldUpdateAdminPass && mounted) {
      _adminPassCtrl.clear();
    }
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Güvenlik ayarları güncellendi.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAdminPassHashed = ref.watch(
      pdksDashboardProvider.select(
        (s) => HasibuSecurityService.isPasswordHashed(
          s.companySettings.adminPassword,
        ),
      ),
    );
    final isBranchScoped = ref.watch(
      pdksDashboardProvider.select((s) => s.isBranchScoped),
    );

    return HasibuFullPageScaffold(
      maxWidth: 860,
      guideTopicId: HasibuGuideTopicId.settingsSecurity,
      title: const Text(
        'Güvenlik & Erişim',
        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
      ),
      bottomBar: Wrap(
        spacing: 8,
        runSpacing: 8,
        alignment: WrapAlignment.end,
        children: [
          FilledButton.icon(
            onPressed: _saveSecurity,
            icon: const Icon(Icons.save_rounded, size: 17),
            label: const Text('Kaydet'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _SecurityCredentialsCard(
            adminUserCtrl: _adminUserCtrl,
            adminPassCtrl: _adminPassCtrl,
            empPinCtrl: _empPinCtrl,
            isAdminPassHashed: isAdminPassHashed,
          ),
          if (!isBranchScoped) ...[
            const SizedBox(height: 14),
            const AppUsersManagementCard(),
          ],
        ],
      ),
    );
  }
}

class _SecurityCredentialsCard extends StatelessWidget {
  final TextEditingController adminUserCtrl;
  final TextEditingController adminPassCtrl;
  final TextEditingController empPinCtrl;
  final bool isAdminPassHashed;

  const _SecurityCredentialsCard({
    required this.adminUserCtrl,
    required this.adminPassCtrl,
    required this.empPinCtrl,
    required this.isAdminPassHashed,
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
      child: Wrap(
        spacing: 12,
        runSpacing: 12,
        children: [
          SizedBox(
            width: 210,
            child: TextField(
              controller: adminUserCtrl,
              decoration: const InputDecoration(
                labelText: 'Yönetici Kullanıcı',
                prefixIcon: Icon(Icons.admin_panel_settings_outlined),
              ),
            ),
          ),
          SizedBox(
            width: 240,
            child: TextField(
              controller: adminPassCtrl,
              obscureText: true,
              decoration: InputDecoration(
                labelText: 'Yönetici Parolası',
                hintText:
                    isAdminPassHashed ? 'Değiştirmek için yeni parola girin' : null,
                prefixIcon: const Icon(Icons.lock_outline_rounded),
              ),
            ),
          ),
          SizedBox(
            width: 210,
            child: TextField(
              controller: empPinCtrl,
              decoration: const InputDecoration(
                labelText: 'Varsayılan Personel Parolası',
                prefixIcon: Icon(Icons.pin_outlined),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
