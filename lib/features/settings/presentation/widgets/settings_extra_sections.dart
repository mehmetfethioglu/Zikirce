import 'package:flutter/material.dart';
import '../../../../core/config/kilerce_contact_config.dart';
import '../../../../core/services/changelog_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../family_profiles/presentation/family_profiles_screen.dart';
import '../../../onboarding/presentation/kilerce_user_guide_screen.dart';
import '../../../profile/presentation/profile_screen.dart';
import '../../../taklit_tagsis/presentation/taklit_tagsis_screen.dart';
import '../privacy_policy_dialog.dart';
import 'recipe_photo_feedback_sheet.dart';
import 'settings_common_widgets.dart';

/// Account, family sensitivity profiles, and official blacklist navigation group.
class SettingsAccountSection extends StatelessWidget {
  const SettingsAccountSection({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SettingsSectionHeader('Hesap & Beslenme'),
        const SizedBox(height: 8),
        SettingsGroupCard(
          children: [
            SettingsNavTile(
              icon: Icons.badge_outlined,
              color: AppColors.primaryEmerald,
              title: 'Profil & Katkı Rozetleri',
              subtitle: 'XP seviyesi, gönüllü rozetleri ve Google hesabı',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ProfileScreen()),
              ),
            ),
            SettingsNavTile(
              icon: Icons.family_restroom_rounded,
              color: AppColors.primaryMint,
              title: 'Aile & Beslenme Profilleri',
              subtitle: 'Glutensiz, laktozsuz, vegan ve hassasiyet filtreleri',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const FamilyProfilesScreen(),
                ),
              ),
            ),
            SettingsNavTile(
              icon: Icons.gpp_maybe_rounded,
              color: AppColors.dangerRed,
              title: 'Bakanlık Taklit & Tağşiş Listesi',
              subtitle: 'Resmi ifşa edilen markaları sorgulayın',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const TaklitTagsisScreen(),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Community recipe photo contribution, support email, and JSON backup groups.
class SettingsFeedbackAndBackupSections extends StatelessWidget {
  final bool isBusy;
  final VoidCallback onOpenFeedbackEmail;
  final VoidCallback onExportBackup;
  final VoidCallback onShowRestoreBackupDialog;

  const SettingsFeedbackAndBackupSections({
    super.key,
    required this.isBusy,
    required this.onOpenFeedbackEmail,
    required this.onExportBackup,
    required this.onShowRestoreBackupDialog,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SettingsSectionHeader('Geri Bildirim & Katkı'),
        const SizedBox(height: 8),
        SettingsGroupCard(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.photo_camera_outlined,
                    size: 18,
                    color: context.accentPrimary,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      KilerceContactConfig.representativeImageShortNotice,
                      style: TextStyle(
                        color: context.textSecondaryColor,
                        fontSize: 12,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SettingsNavTile(
              icon: Icons.add_a_photo_rounded,
              color: AppColors.primaryEmerald,
              title: 'Tarif Fotoğrafı Gönder',
              subtitle:
                  'Yaptığınız yemeğin fotoğrafını paylaşın, gerçek görsel olarak yayınlansın',
              onTap: () => RecipePhotoFeedbackSheet.show(context),
            ),
            SettingsNavTile(
              icon: Icons.mail_outline_rounded,
              color: AppColors.primaryMint,
              title: 'İletişim & Geri Bildirim',
              subtitle: KilerceContactConfig.supportEmail,
              onTap: onOpenFeedbackEmail,
            ),
          ],
        ),
        const SizedBox(height: 20),
        const SettingsSectionHeader('Veri & Yedekleme'),
        const SizedBox(height: 8),
        SettingsGroupCard(
          children: [
            SettingsNavTile(
              icon: Icons.upload_file_rounded,
              color: AppColors.primaryEmerald,
              title: 'Tam Yedek Al (JSON)',
              subtitle: 'Kiler, tarif planı, favoriler ve profili dışa aktar',
              onTap: isBusy ? null : onExportBackup,
            ),
            SettingsNavTile(
              icon: Icons.download_rounded,
              color: AppColors.primaryMint,
              title: 'Yedekten Geri Yükle',
              subtitle: 'JSON yedek metninden tüm Kilerce verilerini geri yükle',
              onTap: isBusy ? null : onShowRestoreBackupDialog,
            ),
          ],
        ),
      ],
    );
  }
}

/// User guide, release notes, privacy policy, and app version footer.
class SettingsLegalAndFooterSection extends StatelessWidget {
  final String appUserId;
  final VoidCallback onCopySupportId;

  const SettingsLegalAndFooterSection({
    super.key,
    required this.appUserId,
    required this.onCopySupportId,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SettingsSectionHeader('Uygulama & Yasal'),
        const SizedBox(height: 8),
        SettingsGroupCard(
          children: [
            SettingsNavTile(
              icon: Icons.menu_book_rounded,
              color: AppColors.primaryEmerald,
              title: 'Kullanım Kılavuzu',
              subtitle: 'Kilerce hızlı başlangıç ve kullanım rehberi',
              onTap: () => KilerceUserGuideScreen.show(
                context,
                markCompletedOnClose: false,
              ),
            ),
            SettingsNavTile(
              icon: Icons.new_releases_outlined,
              color: AppColors.primaryEmerald,
              title: 'Sürüm Notları (v${ChangelogService.currentVersionName})',
              subtitle: 'Kilerce yenilikleri ve güncelleme geçmişi',
              onTap: () => ChangelogService.showHistory(context),
            ),
            SettingsNavTile(
              icon: Icons.privacy_tip_outlined,
              color: AppColors.primaryMint,
              title: 'Gizlilik Politikası & Kullanım Koşulları',
              subtitle: 'Veri güvenliği, kamera izni ve AdMob politikası',
              onTap: () => PrivacyPolicyDialog.show(context),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Center(
          child: Column(
            children: [
              Text(
                'Kilerce v${ChangelogService.currentVersionName}',
                style: TextStyle(
                  color: context.textSecondaryColor,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (appUserId.isNotEmpty) ...[
                const SizedBox(height: 4),
                InkWell(
                  onTap: onCopySupportId,
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    child: Text(
                      'Destek Kimliği: $appUserId (Kopyala)',
                      style: TextStyle(
                        color:
                            context.textSecondaryColor.withValues(alpha: 0.75),
                        fontSize: 11,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
