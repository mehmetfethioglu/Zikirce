import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/release/hasibu_release_notes.dart';
import '../../../../core/services/google_drive_sync_service.dart';
import '../../domain/pdks_models.dart';
import '../providers/pdks_providers.dart';
import '../widgets/hasibu_theme_palette.dart';
import 'settings_branches_terminals_page.dart';
import 'settings_cloud_sync_page.dart';
import 'settings_company_identity_page.dart';
import 'settings_security_page.dart';

// ============================================================================
// AYARLAR ANA LİSTESİ (BAŞLIK LİSTESİ -> YENİ SAYFADA DETAY AYARLAR)
// ============================================================================
class CompanyAndBranchesSettingsView extends ConsumerWidget {
  const CompanyAndBranchesSettingsView({super.key});

  void _pushPage(BuildContext context, Widget page) {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => page),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pal = HasibuPalette.of(context);
    final activeTheme = ref.watch(
      pdksDashboardProvider.select((s) => s.activeThemeMode),
    );
    final settings = ref.watch(
      pdksDashboardProvider.select((s) => s.companySettings),
    );
    final syncStatus = ref.watch(
      pdksDashboardProvider.select((s) => s.syncStatus),
    );
    final branchesCount = ref.watch(
      pdksDashboardProvider.select((s) => s.branches.length),
    );
    final appUsersCount = ref.watch(
      pdksDashboardProvider.select((s) => s.appUsers.length),
    );
    final isBranchScoped = ref.watch(
      pdksDashboardProvider.select((s) => s.isBranchScoped),
    );

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 2, 4, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Ayarlar',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: pal.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Detay ayarları açmak için bir kategori seçin.',
                      style: TextStyle(fontSize: 12.5, color: pal.textSecondary),
                    ),
                  ],
                ),
              ),
              _SettingsHubCard(
                activeTheme: activeTheme,
                settings: settings,
                syncStatus: syncStatus,
                branchesCount: branchesCount,
                appUsersCount: appUsersCount,
                isBranchScoped: isBranchScoped,
                onOpenPage: (page) => _pushPage(context, page),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SettingsHubCard extends StatelessWidget {
  final HasibuThemeMode activeTheme;
  final CompanySettings settings;
  final DriveSyncStatus syncStatus;
  final int branchesCount;
  final int appUsersCount;
  final bool isBranchScoped;
  final ValueChanged<Widget> onOpenPage;

  const _SettingsHubCard({
    required this.activeTheme,
    required this.settings,
    required this.syncStatus,
    required this.branchesCount,
    required this.appUsersCount,
    required this.isBranchScoped,
    required this.onOpenPage,
  });

  @override
  Widget build(BuildContext context) {
    final pal = HasibuPalette.of(context);
    final Color cloudAccent = syncStatus.isTrulySynced
        ? const Color(0xFF10B981)
        : (syncStatus.stage == DriveSyncStage.error
            ? const Color(0xFFDC2626)
            : pal.accent);
    final String cloudSummary = syncStatus.stage == DriveSyncStage.syncing
        ? 'Eşitleniyor...'
        : (syncStatus.isTrulySynced
            ? 'Bağlı • ${settings.syncGmailAccount.isEmpty ? "Google Drive" : settings.syncGmailAccount}'
            : (settings.syncGmailAccount.trim().isNotEmpty
                ? 'Doğrulama bekliyor • ${settings.syncGmailAccount}'
                : 'Henüz bağlanmadı'));

    return Container(
      decoration: BoxDecoration(
        color: pal.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: pal.border),
      ),
      child: Column(
        children: [
          _SettingsHubTile(
            key: const ValueKey('settings_tile_appearance'),
            icon: Icons.palette_outlined,
            accent: pal.accent,
            title: 'Görünüm & Tema',
            subtitle: 'Aktif tema: ${activeTheme.label}',
            onTap: () => onOpenPage(const AppearanceSettingsPage()),
          ),
          Divider(height: 1, color: pal.border),
          _SettingsHubTile(
            key: const ValueKey('settings_tile_company'),
            icon: Icons.business_outlined,
            accent: const Color(0xFF0284C7),
            title: 'Kurumsal Kimlik & Senkronizasyon',
            subtitle:
                '${settings.companyName} · Oto çekim ${settings.autoPollEnabled ? "${settings.autoPollMinutes} dk" : "kapalı"}',
            onTap: () => onOpenPage(const CompanyIdentitySettingsPage()),
          ),
          Divider(height: 1, color: pal.border),
          _SettingsHubTile(
            key: const ValueKey('settings_tile_security'),
            icon: Icons.shield_outlined,
            accent: const Color(0xFF6366F1),
            title: 'Güvenlik & Erişim',
            subtitle:
                'Yönetici: ${settings.adminUsername}${!isBranchScoped ? " · $appUsersCount yetkili kullanıcı" : ""}',
            onTap: () => onOpenPage(const SecuritySettingsPage()),
          ),
          Divider(height: 1, color: pal.border),
          _SettingsHubTile(
            key: const ValueKey('settings_tile_cloud'),
            icon: Icons.cloud_done_outlined,
            accent: cloudAccent,
            title: 'Bulut Yedekleme & Google Drive',
            subtitle: cloudSummary,
            onTap: () => onOpenPage(const CloudSyncSettingsPage()),
          ),
          Divider(height: 1, color: pal.border),
          _SettingsHubTile(
            key: const ValueKey('settings_tile_branches'),
            icon: Icons.hub_outlined,
            accent: const Color(0xFF059669),
            title: 'Şubeler & PDKS Terminalleri',
            subtitle: '$branchesCount şube · Cihaz bağlantısı & veri çekme',
            onTap: () => onOpenPage(const BranchesAndTerminalsSettingsPage()),
          ),
          Divider(height: 1, color: pal.border),
          _SettingsHubTile(
            key: const ValueKey('settings_tile_about'),
            icon: Icons.info_outline_rounded,
            accent: const Color(0xFF64748B),
            title: 'Uygulama & Sürüm Bilgisi',
            subtitle: 'Hasibu $hasibuFullVersionLabel · Kullanım Kılavuzu',
            onTap: () => onOpenPage(const AboutReleaseSettingsPage()),
          ),
        ],
      ),
    );
  }
}

class _SettingsHubTile extends StatelessWidget {
  final IconData icon;
  final Color accent;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _SettingsHubTile({
    super.key,
    required this.icon,
    required this.accent,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final pal = HasibuPalette.of(context);
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 20, color: accent),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: pal.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: pal.textSecondary),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(Icons.chevron_right_rounded, size: 20, color: pal.textMuted),
            ],
          ),
        ),
      ),
    );
  }
}
