import 'package:flutter/material.dart';

import '../../../../core/guide/hasibu_user_guide_models.dart';
import '../../../../core/services/external_url_launcher.dart';
import '../widgets/hasibu_theme_palette.dart';

/// Kılavuz bölüm kimliğine göre uygun Material ikonunu döndürür.
IconData hasibuGuideIconForTopic(String topicId) {
  return switch (topicId) {
    HasibuGuideTopicId.livePdks => Icons.dashboard_rounded,
    HasibuGuideTopicId.attendanceReport => Icons.assessment_rounded,
    HasibuGuideTopicId.monthlyPuantaj => Icons.grid_on_rounded,
    HasibuGuideTopicId.leavesReports => Icons.medical_information_rounded,
    HasibuGuideTopicId.attendanceCorrection => Icons.edit_calendar_rounded,
    HasibuGuideTopicId.hrRequests => Icons.fact_check_rounded,
    HasibuGuideTopicId.faceTerminals => Icons.face_retouching_natural_rounded,
    HasibuGuideTopicId.branchQrGps => Icons.location_on_rounded,
    HasibuGuideTopicId.employeePortal => Icons.badge_rounded,
    HasibuGuideTopicId.employeesMgmt => Icons.manage_accounts_rounded,
    HasibuGuideTopicId.shiftsSettings => Icons.schedule_rounded,
    HasibuGuideTopicId.companyBranches => Icons.settings_rounded,
    HasibuGuideTopicId.settingsAppearance => Icons.palette_rounded,
    HasibuGuideTopicId.settingsCompany => Icons.business_rounded,
    HasibuGuideTopicId.settingsSecurity => Icons.shield_rounded,
    HasibuGuideTopicId.settingsCloud => Icons.cloud_done_rounded,
    HasibuGuideTopicId.settingsBranches => Icons.hub_rounded,
    HasibuGuideTopicId.settingsAbout => Icons.info_outline_rounded,
    HasibuGuideTopicId.login => Icons.login_rounded,
    _ => Icons.menu_book_rounded,
  };
}

/// Kılavuz kartlarının ortak başlık satırı.
class HasibuGuideHeadingRow extends StatelessWidget {
  final IconData icon;
  final Color accent;
  final String title;

  const HasibuGuideHeadingRow({
    super.key,
    required this.icon,
    required this.accent,
    required this.title,
  });

  @override
  Widget build(BuildContext context) {
    final pal = HasibuPalette.of(context);
    return Row(
      children: [
        Icon(icon, size: 18, color: accent),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: pal.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}

/// YouTube video rehberleri kartı; video yoksa "yakında eklenecektir" bilgisini gösterir.
class HasibuGuideVideoBanner extends StatelessWidget {
  final List<HasibuGuideVideoLink> videos;

  const HasibuGuideVideoBanner({
    super.key,
    required this.videos,
  });

  @override
  Widget build(BuildContext context) {
    final pal = HasibuPalette.of(context);
    if (videos.isEmpty) {
      return Container(
        key: const ValueKey('guide_video_coming_soon'),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: pal.subtle,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: pal.border),
        ),
        child: Row(
          children: [
            Icon(
              Icons.ondemand_video_rounded,
              size: 20,
              color: pal.textSecondary,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Video Rehber (YouTube): Bu sayfa için anlatım videosu yakında eklenecektir.',
                style: TextStyle(
                  fontSize: 12,
                  color: pal.textSecondary,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      key: const ValueKey('guide_video_list_card'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: pal.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: const Color(0xFFDC2626).withValues(alpha: 0.35),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const HasibuGuideHeadingRow(
            icon: Icons.play_circle_filled_rounded,
            accent: Color(0xFFDC2626),
            title: 'YouTube Video Rehberleri',
          ),
          const SizedBox(height: 10),
          for (var i = 0; i < videos.length; i++) ...[
            _GuideVideoLinkTile(video: videos[i], index: i),
            if (i < videos.length - 1) const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }
}

class _GuideVideoLinkTile extends StatelessWidget {
  final HasibuGuideVideoLink video;
  final int index;

  const _GuideVideoLinkTile({
    required this.video,
    required this.index,
  });

  Future<void> _openVideo(BuildContext context) async {
    final status = await ExternalUrlLauncher.openUrl(video.url);
    if (!context.mounted) return;
    if (status == ExternalUrlLaunchStatus.copiedFallback) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Video bağlantısı panoya kopyalandı.'),
        ),
      );
    } else if (status == ExternalUrlLaunchStatus.invalidUrl) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Video bağlantısı geçerli bir web adresi değil.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final pal = HasibuPalette.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: pal.subtle,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: pal.border),
      ),
      child: Wrap(
        spacing: 10,
        runSpacing: 8,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.play_arrow_rounded,
                color: Color(0xFFDC2626),
                size: 20,
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      video.title,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: pal.textPrimary,
                      ),
                    ),
                    if (video.durationLabel != null &&
                        video.durationLabel!.trim().isNotEmpty)
                      Text(
                        'Süre: ${video.durationLabel}',
                        style: TextStyle(
                          fontSize: 11,
                          color: pal.textSecondary,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          FilledButton.icon(
            key: ValueKey('guide_watch_video_$index'),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
              foregroundColor: Colors.white,
              visualDensity: VisualDensity.compact,
            ),
            onPressed: () => _openVideo(context),
            icon: const Icon(Icons.open_in_new_rounded, size: 15),
            label: const Text('İzle'),
          ),
        ],
      ),
    );
  }
}
