import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/providers/google_drive_backup_provider.dart';
import '../../../../core/providers/tv_mode_provider.dart';
import '../../../../core/services/changelog_service.dart';
import '../../../../core/services/haptic_service.dart';
import '../../../../core/session/session_providers.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../../dashboard/presentation/widgets/whats_new_bottom_sheet.dart';
import '../../../kuran/providers/kuran_providers.dart';
import '../../providers/settings_provider.dart';
import '../widgets/settings_ios_list_kit.dart';
import '../widgets/settings_master_groups.dart';
import 'settings_about_support_page.dart';
import 'settings_appearance_page.dart';
import 'settings_cloud_backup_page.dart';
import 'settings_daily_goals_page.dart';
import 'settings_hifz_page.dart';
import 'settings_notifications_page.dart';
import 'settings_profile_page.dart';
import 'settings_quran_page.dart';
import 'settings_sound_page.dart';
import 'settings_tv_mode_page.dart';
import 'widgets_preview_screen.dart';

/// Modern iOS 18 / HyperOS 2 tarzı gruplu liste Ayarlar ana ekranı.
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  late final TextEditingController _searchController;
  String _searchQuery = '';
  bool _isGoogleSignedIn = false;
  String _googleUserEmail = '';
  String _versionName = ChangelogService.effectiveVersionName;
  int _versionCode = ChangelogService.effectiveVersionCode;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    _loadHeaderStatus();
  }

  Future<void> _loadHeaderStatus() async {
    try {
      final drive = ref.read(googleDriveBackupServiceProvider);
      final signedIn = await drive.isSignedIn();
      final email = await drive.getUserEmail() ?? '';
      final ver = await ChangelogService.getRuntimeVersion();
      if (mounted) {
        setState(() {
          _isGoogleSignedIn = signedIn;
          _googleUserEmail = email;
          _versionName = ver.versionName;
          _versionCode = ver.versionCode;
        });
      }
    } catch (e) {
      debugPrint('[SettingsScreen] status load error: $e');
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openDetailPage(Widget page) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }

  SettingsMenuGroup _accountGroup(
    AppLocalizations l10n,
    SettingsState settings,
    int sessionCount,
  ) {
    final isTr = l10n.isTurkish;
    return SettingsMenuGroup(
      sectionTitle: isTr ? 'Hesap, Yedek & Hedefler' : 'Account, Sync & Goals',
      items: [
        SettingsMenuEntry(
          icon: Icons.people_alt_rounded,
          iconBgColor: const Color(0xFF0A84FF),
          title: isTr ? 'Çoklu Oturum ve Hesaplar' : 'Multi-Session & Accounts',
          trailingText: '$sessionCount ${isTr ? 'Profil' : 'Profiles'}',
          keywords: 'session profil hesap multi account kullanıcı',
          onTap: () => context.push('/sessions'),
        ),
        SettingsMenuEntry(
          icon: Icons.cloud_sync_rounded,
          iconBgColor: const Color(0xFF34C759),
          title: l10n.settingsGoogleCloudAccount,
          trailingText: _isGoogleSignedIn
              ? (_googleUserEmail.isNotEmpty ? _googleUserEmail : 'Google Drive')
              : (isTr ? 'Yerel' : 'Local'),
          keywords: 'google drive cloud bulut yedek backup restore',
          onTap: () => _openDetailPage(const SettingsCloudBackupPage()),
        ),
        SettingsMenuEntry(
          icon: Icons.flag_rounded,
          iconBgColor: const Color(0xFFFF2D55),
          title: l10n.settingsDailyGoalsSection,
          trailingText: settings.isExcusedModeEnabled
              ? (isTr ? 'Zaruri Hal 🌸' : 'Excused 🌸')
              : '${settings.dailyZikirGoal} / ${settings.dailyQuranGoal}s',
          keywords: 'hedef zikir kuran namaz kaza hafızlık zaruri hal altın gün',
          onTap: () => _openDetailPage(const SettingsDailyGoalsPage()),
        ),
      ],
    );
  }

  SettingsMenuGroup _displayGroup(AppLocalizations l10n, bool isTvMode) {
    final isTr = l10n.isTurkish;
    return SettingsMenuGroup(
      sectionTitle: isTr ? 'Görünüm, Ses & Ekran' : 'Display, Sound & Screen',
      items: [
        SettingsMenuEntry(
          icon: Icons.palette_rounded,
          iconBgColor: const Color(0xFF5856D6),
          title: l10n.settingsAppearanceSection,
          trailingText: isTr ? 'Türkçe / Tema' : 'English / Theme',
          keywords: 'tema renk dil ekran kilit başlangıç paylaşım appearance',
          onTap: () => _openDetailPage(const SettingsAppearancePage()),
        ),
        SettingsMenuEntry(
          icon: Icons.volume_up_rounded,
          iconBgColor: const Color(0xFFFF9500),
          title: l10n.settingsSoundSettingsSection,
          keywords: 'ses titreşim haptic efekt audio sound vibration',
          onTap: () => _openDetailPage(const SettingsSoundPage()),
        ),
        SettingsMenuEntry(
          icon: Icons.tv_rounded,
          iconBgColor: const Color(0xFF007AFF),
          title: isTr ? 'Zikirce TV & Rahle Modu' : 'Zikirce TV & Lectern',
          trailingText: isTvMode ? (isTr ? 'Açık' : 'On') : (isTr ? 'Kapalı' : 'Off'),
          keywords: 'tv kumanda yansıt cast airplay miracast rahle',
          onTap: () => _openDetailPage(const SettingsTvModePage()),
        ),
      ],
    );
  }

  SettingsMenuGroup _worshipGroup(
    AppLocalizations l10n,
    SettingsState settings,
    String quranFont,
  ) {
    final isTr = l10n.isTurkish;
    final activePrayers =
        settings.prayerNotifications.values.where((v) => v).length;
    return SettingsMenuGroup(
      sectionTitle: isTr ? 'İbadet & İçerik' : 'Worship & Content',
      items: [
        SettingsMenuEntry(
          icon: Icons.notifications_active_rounded,
          iconBgColor: const Color(0xFFFF3B30),
          title: l10n.settingsNotificationsSection,
          trailingText: settings.isNamazReminderEnabled
              ? '$activePrayers ${isTr ? 'Vakit' : 'Prayers'}'
              : (isTr ? 'Kapalı' : 'Off'),
          keywords: 'bildirim namaz vakit ezan hatırlatıcı pil xiaomi hyperos',
          onTap: () => _openDetailPage(const SettingsNotificationsPage()),
        ),
        SettingsMenuEntry(
          icon: Icons.menu_book_rounded,
          iconBgColor: const Color(0xFF30B0C7),
          title: l10n.settingsKuranSection,
          trailingText: '$quranFont • ${settings.downloadedAudioCount}',
          keywords: 'kuran hat yazı boyut cüz ses ezber lafzatullah',
          onTap: () => _openDetailPage(const SettingsQuranPage()),
        ),
        SettingsMenuEntry(
          icon: Icons.school_rounded,
          iconBgColor: const Color(0xFF0D9488),
          title: isTr ? 'Hafızlık Ayarları' : 'Hifz Settings',
          keywords: 'hafızlık ezber fsrs refik hatim defter program talim',
          onTap: () => _openDetailPage(const SettingsHifzPage()),
        ),
      ],
    );
  }

  SettingsMenuGroup _supportGroup(AppLocalizations l10n) {
    final isTr = l10n.isTurkish;
    return SettingsMenuGroup(
      sectionTitle: isTr ? 'Destek & Araçlar' : 'Support & Tools',
      items: [
        SettingsMenuEntry(
          icon: Icons.widgets_rounded,
          iconBgColor: const Color(0xFF5E5CE6),
          title: isTr ? 'Ana Ekran Widget\'ları' : 'Home Screen Widgets',
          keywords: 'widget ana ekran kestirme',
          onTap: () => _openDetailPage(const WidgetsPreviewScreen()),
        ),
        SettingsMenuEntry(
          icon: Icons.help_center_rounded,
          iconBgColor: const Color(0xFF34C759),
          title: l10n.translate('Settings_GuideBtn'),
          keywords: 'kılavuz rehber yardım nasıl guide',
          onTap: () => context.push('/guide'),
        ),
        SettingsMenuEntry(
          icon: Icons.info_rounded,
          iconBgColor: const Color(0xFF8E8E93),
          title: l10n.settingsAboutSection,
          keywords: 'destek geri bildirim fıkıh sürüm gizlilik hakkında',
          onTap: () => _openDetailPage(
            SettingsAboutSupportPage(defaultUserEmail: _googleUserEmail),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final settings = ref.watch(userSettingsProvider);
    final activeSession = ref.watch(activeSessionProvider);
    final sessionCount = ref.watch(sessionListProvider.select((s) => s.length));
    final isTvMode = ref.watch(isTvModeProvider);
    final quranFont = ref.watch(quranFontFamilyProvider);
    final groups = [
      _accountGroup(l10n, settings, sessionCount),
      _displayGroup(l10n, isTvMode),
      _worshipGroup(l10n, settings, quranFont),
      _supportGroup(l10n),
    ];

    return Scaffold(
      backgroundColor: colors.pageBackground,
      appBar: AppBar(
        backgroundColor: colors.pageBackground,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: Navigator.of(context).canPop()
            ? IconButton(
                icon: Icon(Icons.arrow_back_ios_new_rounded, size: 19, color: colors.primaryText),
                onPressed: () => Navigator.of(context).pop(),
              )
            : null,
        title: Text(
          l10n.settingsTitle,
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: colors.primaryText, letterSpacing: -0.3),
        ),
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 36),
            children: [
              SettingsSearchPill(
                controller: _searchController,
                query: _searchQuery,
                colors: colors,
                hintText: l10n.isTurkish ? 'Ayarlarda ara' : 'Search settings',
                onChanged: (v) => setState(() => _searchQuery = v),
                onClear: () {
                  _searchController.clear();
                  setState(() => _searchQuery = '');
                },
              ),
              if (_searchQuery.trim().isEmpty) ...[
                const SizedBox(height: 14),
                SettingsProfileHeroCard(
                  displayName: settings.userDisplayName,
                  profileImage: settings.userProfileImage,
                  subtitle: _isGoogleSignedIn && _googleUserEmail.isNotEmpty
                      ? '${activeSession.displayName} • $_googleUserEmail'
                      : '${activeSession.displayName} ($sessionCount ${l10n.isTurkish ? 'Profil' : 'Profiles'})',
                  isCloudConnected: _isGoogleSignedIn,
                  colors: colors,
                  l10n: l10n,
                  onTap: () => _openDetailPage(const SettingsProfilePage()),
                ),
              ],
              for (final group in groups)
                if (group.items.any((it) => it.matches(_searchQuery))) ...[
                  SettingsSectionLabel(title: group.sectionTitle),
                  SettingsGroupedCard(
                    children: [
                      for (final item in group.items)
                        if (item.matches(_searchQuery))
                          SettingsNavigationTile(
                            icon: item.icon,
                            iconBgColor: item.iconBgColor,
                            title: item.title,
                            subtitle: item.subtitle,
                            trailingText: item.trailingText,
                            onTap: item.onTap,
                          ),
                    ],
                  ),
                ],
              const SizedBox(height: 24),
              Center(
                child: InkWell(
                  onTap: () {
                    HapticService.selectionClick();
                    WhatsNewBottomSheet.showHistory(context);
                  },
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    child: Text(
                      ChangelogService.formatVersionLabel(isTurkish: l10n.isTurkish, versionName: _versionName, versionCode: _versionCode),
                      style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: colors.secondaryTextAlt),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
