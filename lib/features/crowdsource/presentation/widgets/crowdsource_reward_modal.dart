import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../monetization/domain/subscription_service.dart';

/// Photo capture slot tile used inside [CrowdsourceContributionSheet].
class CrowdsourcePhotoTile extends StatelessWidget {
  final String title;
  final IconData icon;
  final bool isCaptured;
  final VoidCallback onTap;

  const CrowdsourcePhotoTile({
    super.key,
    required this.title,
    required this.icon,
    required this.isCaptured,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final activeColor = isCaptured ? AppColors.primaryEmerald : AppColors.primaryMint;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        decoration: BoxDecoration(
          color: isCaptured ? AppColors.primaryEmerald.withValues(alpha: 0.12) : context.surfaceColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isCaptured ? AppColors.primaryEmerald : context.cardBorderColor,
            width: isCaptured ? 1.8 : 1.0,
          ),
        ),
        child: Column(
          children: [
            Icon(isCaptured ? Icons.check_circle : icon, color: activeColor, size: 28),
            const SizedBox(height: 6),
            Text(
              title,
              style: TextStyle(
                color: isCaptured ? AppColors.primaryEmerald : context.textPrimaryColor,
                fontSize: 11,
                fontWeight: isCaptured ? FontWeight.bold : FontWeight.w500,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 2),
            Text(
              isCaptured ? 'Fotoğraf Alındı' : 'Foto Çek & Oku',
              style: TextStyle(
                color: isCaptured ? AppColors.primaryEmerald : context.textSecondaryColor,
                fontSize: 9,
                fontWeight: isCaptured ? FontWeight.bold : FontWeight.normal,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

/// Celebration dialog shown after submitting a verified crowdsource product contribution.
void showCrowdsourceRewardModal(BuildContext context, ContributionRewardResult reward) {
  final textPrimary = context.textPrimaryColor;
  showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: context.surfaceColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Row(
        children: [
          Icon(
            reward.reachedMilestone ? Icons.workspace_premium : Icons.stars,
            color: AppColors.cautionGold,
            size: 28,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              reward.reachedMilestone ? '🎉 TEBRİKLER! HEDİYE KAZANDINIZ' : '⭐ Katkı Ödülü Kazanıldı',
              style: TextStyle(color: textPrimary, fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(reward.message, style: TextStyle(color: textPrimary, fontSize: 14, height: 1.4)),
          if (reward.generatedGiftCode != null) ...[
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.primaryEmerald.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.primaryEmerald),
              ),
              child: Column(
                children: [
                  Text('1 AYLIK PRO HEDİYE KODUNUZ:', style: TextStyle(color: context.textSecondaryColor, fontSize: 11, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  SelectableText(
                    reward.generatedGiftCode!,
                    style: const TextStyle(color: AppColors.primaryEmerald, fontSize: 20, fontWeight: FontWeight.bold, letterSpacing: 1.5),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryEmerald,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                icon: const Icon(Icons.share, size: 18),
                label: const Text('Hediyeyi Arkadaşınla Paylaş'),
                onPressed: () {
                  Share.share(
                    'Sana Kilerce / OrganicScore uygulamasında 1 Aylık Ücretsiz PRO Üyelik hediyesi gönderdim! 🎁\n\nHediye Kodun: ${reward.generatedGiftCode}',
                  );
                },
              ),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Harika!', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.primaryEmerald)),
        ),
      ],
    ),
  );
}
