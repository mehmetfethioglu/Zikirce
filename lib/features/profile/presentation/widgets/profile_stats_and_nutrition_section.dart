import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../family_profiles/domain/family_profile_engine.dart';
import '../../domain/user_profile_service.dart';

/// 2x2 grid displaying contribution metrics for the user's profile.
class ProfileStatsGrid extends StatelessWidget {
  final UserProfile profile;

  const ProfileStatsGrid({super.key, required this.profile});

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      crossAxisCount: 2,
      crossAxisSpacing: 10,
      mainAxisSpacing: 10,
      shrinkWrap: true,
      childAspectRatio: 2.1,
      physics: const NeverScrollableScrollPhysics(),
      children: [
        _StatMetricTile(
          icon: Icons.qr_code_scanner_rounded,
          label: 'Barkod Taraması',
          value: '${profile.totalScans}',
          color: AppColors.primaryMint,
        ),
        _StatMetricTile(
          icon: Icons.add_photo_alternate_rounded,
          label: 'Topluluk Katkısı',
          value: '${profile.totalContributions}',
          color: AppColors.cautionGold,
        ),
        _StatMetricTile(
          icon: Icons.shield_outlined,
          label: 'Boykot Doğrulaması',
          value: '${profile.totalBoycottReports}',
          color: AppColors.dangerRed,
        ),
        _StatMetricTile(
          icon: Icons.eco_rounded,
          label: 'Temiz Gıda Tercihi',
          value: '${profile.healthyChoices}',
          color: AppColors.primaryEmerald,
        ),
      ],
    );
  }
}

class _StatMetricTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _StatMetricTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.cardBorderColor),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(value, style: TextStyle(color: context.textPrimaryColor, fontWeight: FontWeight.bold, fontSize: 16)),
                Text(label, style: TextStyle(color: context.textSecondaryColor, fontSize: 11), maxLines: 1, overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Summary card linking to family health profiles and personal scoring sensitivities.
class ProfileNutritionScoringCard extends StatelessWidget {
  final FamilyProfile? activeProfile;
  final String presetLabel;
  final VoidCallback onOpenFamilyProfiles;
  final VoidCallback onOpenSensitivities;

  const ProfileNutritionScoringCard({
    super.key,
    required this.activeProfile,
    required this.presetLabel,
    required this.onOpenFamilyProfiles,
    required this.onOpenSensitivities,
  });

  @override
  Widget build(BuildContext context) {
    final textPrimary = context.textPrimaryColor;
    final textSecondary = context.textSecondaryColor;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.primaryMint.withValues(alpha: isDark ? 0.35 : 0.25)),
        boxShadow: [BoxShadow(color: AppColors.primaryMint.withValues(alpha: 0.05), blurRadius: 14, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: AppColors.primaryMint.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)),
                child: const Icon(Icons.health_and_safety_outlined, color: AppColors.primaryMint, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Puanlama & Sağlık Tercihlerim', style: TextStyle(color: textPrimary, fontSize: 15, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 2),
                    Text(
                      activeProfile != null ? 'Aktif Profil: ${activeProfile!.profileName}' : 'Kişisel sağlık hedeflerinizi belirleyin',
                      style: TextStyle(color: textSecondary, fontSize: 11),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primaryEmerald.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.primaryEmerald.withValues(alpha: 0.25)),
                ),
                child: Text(
                  presetLabel,
                  style: const TextStyle(color: AppColors.primaryEmerald, fontSize: 10, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Ürün taramalarındaki "% Uyum Skoru" şeker, katkı, palm yağı ve tuz hassasiyetlerinize göre anlık kişiselleştirilir.',
            style: TextStyle(color: textSecondary, fontSize: 12, height: 1.35),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onOpenFamilyProfiles,
                  icon: const Icon(Icons.people_outline_rounded, size: 16),
                  label: const Text('Aile Profilleri', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: textPrimary,
                    side: BorderSide(color: context.cardBorderColor),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: onOpenSensitivities,
                  icon: const Icon(Icons.tune_rounded, size: 16, color: Colors.white),
                  label: const Text('Hassasiyetler', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryEmerald,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    elevation: 0,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
