import 'package:flutter/material.dart';
import '../../../../core/services/changelog_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../family_profiles/presentation/family_profiles_screen.dart';
import '../../../monetization/presentation/paywall_screen.dart';
import '../../../settings/presentation/kilerce_settings_screen.dart';
import '../../../taklit_tagsis/presentation/taklit_tagsis_screen.dart';
import '../kilerce_secondary_pages.dart';

/// Kilerim, Barkod & Analiz cards alongside Profile, Settings & Safety cards.
class ShoppingHubToolsSection extends StatelessWidget {
  final int pantryCount;
  final int rescueCount;
  final bool isPro;
  final int adProgress;
  final bool sktRemindersEnabled;
  final ValueChanged<bool> onToggleSktReminders;
  final VoidCallback onRefreshPrefs;

  const ShoppingHubToolsSection({
    super.key,
    required this.pantryCount,
    required this.rescueCount,
    required this.isPro,
    required this.adProgress,
    required this.sktRemindersEnabled,
    required this.onToggleSktReminders,
    required this.onRefreshPrefs,
  });

  @override
  Widget build(BuildContext context) {
    final textPrimary = context.textPrimaryColor;
    final textSecondary = context.textSecondaryColor;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Mutfak & Profil',
          style: TextStyle(
            color: textPrimary,
            fontSize: 15.5,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _QuickPageEntryCard(
                icon: Icons.kitchen_rounded,
                iconBg: context.pastelSageTint,
                iconColor: context.accentPrimary,
                title: 'Kilerim',
                subtitle: '$pantryCount ürün',
                badgeText: rescueCount > 0 ? '$rescueCount tazelik' : null,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const KilerPantryPage()),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _QuickPageEntryCard(
                icon: Icons.qr_code_scanner_rounded,
                iconBg: context.pastelSkyTint,
                iconColor: context.accentSecondary,
                title: 'Barkod & Analiz',
                subtitle: 'Barkod & etiket tara',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const BarcodeScannerPage()),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        _HubNavigationCard(
          icon: Icons.family_restroom_rounded,
          color: AppColors.primaryEmerald,
          title: 'Aile & Beslenme Profilleri',
          subtitle:
              'Çocuk profili, Glutensiz, Laktozsuz, Vegan ve Şekersiz filtrelerini yönetin',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const FamilyProfilesScreen()),
            ),
        ),
        const SizedBox(height: 10),
        _HubNavigationCard(
          icon: Icons.settings_rounded,
          color: AppColors.primaryMint,
          title: 'Uygulama Ayarları',
          subtitle: 'Tema, yedekleme, profil rozetleri ve gizlilik politikası',
            onTap: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const KilerceSettingsScreen()),
              );
              onRefreshPrefs();
            },
        ),
        const SizedBox(height: 10),
        _HubNavigationCard(
          icon: Icons.workspace_premium_rounded,
          color: isPro ? AppColors.primaryEmerald : AppColors.cautionGold,
          title: isPro ? 'Kilerce Pro Aktif' : 'Kilerce Pro & Reklam Ödülleri',
          subtitle: isPro
              ? 'Sınırsız 23.933+ tarif & reklamsız deneyimi yönetin'
              : 'Abonelik paketleri veya 3 reklam ile +3 saat Pro ($adProgress/3)',
          onTap: () async {
            await PaywallScreen.show(context);
            onRefreshPrefs();
          },
        ),
        const SizedBox(height: 10),
        _HubNavigationCard(
          icon: Icons.gpp_maybe_rounded,
          color: AppColors.dangerRed,
          title: 'Bakanlık Taklit & Tağşiş Kara Listesi',
          subtitle:
              'Tarım ve Orman Bakanlığı resmi ifşa listesinde markaları sorgulayın',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const TaklitTagsisScreen()),
            ),
        ),
        const SizedBox(height: 10),
        _HubNavigationCard(
          icon: Icons.new_releases_rounded,
          color: AppColors.primaryMint,
          title: 'Kilerce Sürüm Notları (v${ChangelogService.currentVersionName})',
          subtitle: 'Yeni eklenen akıllı kiler, fiş OCR ve şef özelliklerini inceleyin',
          onTap: () => ChangelogService.showHistory(context),
        ),
        const SizedBox(height: 10),
        Semantics(
          toggled: sktRemindersEnabled,
          label: 'Tazelik ve israf hatırlatma bildirimleri',
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BioMinimalUi.cardDecoration(context, radius: 16),
            child: Material(
              type: MaterialType.transparency,
              child: SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              activeThumbColor: AppColors.primaryEmerald,
              secondary: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.cautionGold.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.notifications_active_rounded,
                  color: AppColors.cautionGold,
                  size: 22,
                ),
              ),
              title: Text(
                'Tazelik Hatırlatıcısı',
                style: TextStyle(
                  color: textPrimary,
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
              subtitle: Text(
                'Dolaptaki ürünler tazeliğini kaybetmeden günlük nazik hatırlatma',
                style: TextStyle(color: textSecondary, fontSize: 11.5),
              ),
              value: sktRemindersEnabled,
              onChanged: onToggleSktReminders,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _QuickPageEntryCard extends StatelessWidget {
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String title;
  final String subtitle;
  final String? badgeText;
  final VoidCallback onTap;

  const _QuickPageEntryCard({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    this.badgeText,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BioMinimalUi.cardDecoration(context, radius: 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: iconBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: iconColor, size: 20),
                ),
                const Spacer(),
                if (badgeText != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: context.pastelPeachTint,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      badgeText!,
                      style: TextStyle(
                        color: context.accentWarm,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  )
                else
                  Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 13,
                    color: context.textSecondaryColor,
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: context.textPrimaryColor,
                fontSize: 14.5,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: context.textSecondaryColor,
                fontSize: 11.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HubNavigationCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _HubNavigationCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BioMinimalUi.cardDecoration(context, radius: 16),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: context.textPrimaryColor,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: context.textSecondaryColor,
                      fontSize: 11.5,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_ios_rounded,
              size: 15,
              color: context.textSecondaryColor,
            ),
          ],
        ),
      ),
    );
  }
}
