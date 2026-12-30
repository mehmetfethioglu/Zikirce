import 'package:flutter/material.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/providers/tv_mode_provider.dart';
import '../../../../core/services/haptic_service.dart';
import '../../../../core/services/organic_recommend_milestone_service.dart';
import 'settings_ios_list_kit.dart';

/// İbadeti bölmeyen, gönüllü "Sevdiklerine Tavsiye Et" ve "Mağazada Değerlendir" grubu.
class OrganicRecommendRateTile extends StatelessWidget {
  final OrganicRecommendMilestoneService service;

  const OrganicRecommendRateTile({
    super.key,
    this.service = const OrganicRecommendMilestoneService(),
  });

  @override
  Widget build(BuildContext context) {
    if (TvModeService.isHardwareTv || TvModeService.isTvModeActive) {
      return const SizedBox.shrink();
    }
    final isTr = context.l10n.isTurkish;
    final platform = Theme.of(context).platform;

    return SettingsGroupedCard(
      children: [
        SettingsNavigationTile(
          key: const Key('organic_recommend_share_tile'),
          icon: Icons.volunteer_activism_rounded,
          iconBgColor: const Color(0xFF1F7A5C),
          title: isTr ? 'Sevdiklerine Tavsiye Et' : 'Recommend to Loved Ones',
          subtitle: isTr
              ? 'Reklamsız ve sade ibadet deneyimini paylaşın'
              : 'Share an ad-free, peaceful worship companion',
          onTap: () async {
            HapticService.selectionClick();
            await service.launchRecommendShare(
              isTurkish: isTr,
              context: context,
            );
          },
        ),
        SettingsNavigationTile(
          key: const Key('organic_recommend_rate_tile'),
          icon: Icons.star_outline_rounded,
          iconBgColor: const Color(0xFFD97706),
          title: isTr ? 'Mağazada Değerlendir' : 'Rate on Store',
          subtitle: isTr
              ? 'Dilerseniz görüşlerinizi mağazada paylaşabilirsiniz'
              : 'Optionally share your thoughts on the app store',
          onTap: () async {
            HapticService.selectionClick();
            final opened = await service.openStoreReviewPage(platform);
            if (!opened && context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    isTr
                        ? 'Mağaza sayfası açılamadı.'
                        : 'Could not open the store page.',
                  ),
                ),
              );
            }
          },
        ),
      ],
    );
  }
}
