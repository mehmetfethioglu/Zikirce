import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/kilerce_logo_mark.dart';
import '../../../settings/presentation/widgets/recipe_photo_feedback_sheet.dart';

/// Immutable presentation metadata for a static slide in [KilerceUserGuideScreen].
class GuideSlideSpec {
  final IconData icon;
  final Color accentColor;
  final String badge;
  final String title;
  final String description;
  final List<String> bullets;
  final bool showLogo;
  final bool isInteractivePantrySlide;
  final bool isNotificationSlide;
  final bool isPhotoContributionSlide;

  const GuideSlideSpec({
    required this.icon,
    required this.accentColor,
    required this.badge,
    required this.title,
    required this.description,
    required this.bullets,
    this.showLogo = false,
    this.isInteractivePantrySlide = false,
    this.isNotificationSlide = false,
    this.isPhotoContributionSlide = false,
  });
}

/// Renders a standard informational onboarding slide with optional action CTA.
class UserGuideSlideCard extends StatelessWidget {
  final GuideSlideSpec slide;
  final bool notificationsActivated;
  final VoidCallback onActivateNotifications;

  const UserGuideSlideCard({
    super.key,
    required this.slide,
    required this.notificationsActivated,
    required this.onActivateNotifications,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: slide.accentColor.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              slide.badge,
              style: TextStyle(
                color: slide.accentColor,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 18),
          Center(
            child: Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                color: slide.accentColor.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(28),
                border: Border.all(
                  color: slide.accentColor.withValues(alpha: 0.35),
                ),
              ),
              child: Center(
                child: slide.showLogo
                    ? const KilerceLogoMark(size: 56, borderRadius: 16)
                    : Icon(slide.icon, size: 46, color: slide.accentColor),
              ),
            ),
          ),
          const SizedBox(height: 22),
          Text(
            slide.title,
            style: TextStyle(
              color: context.textPrimaryColor,
              fontSize: 22,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            slide.description,
            style: TextStyle(
              color: context.textSecondaryColor,
              fontSize: 14,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 16),
          ...slide.bullets.map(
            (bullet) => _GuideBulletRow(
              bullet: bullet,
              accentColor: slide.accentColor,
            ),
          ),
          if (slide.isNotificationSlide) ...[
            const SizedBox(height: 6),
            _SlideActionButton(
              icon: notificationsActivated
                  ? Icons.notifications_active_rounded
                  : Icons.notification_add_rounded,
              label: notificationsActivated
                  ? 'Bildirimler Aktif'
                  : 'Bildirimleri Aktifleştir',
              onPressed: onActivateNotifications,
            ),
          ],
          if (slide.isPhotoContributionSlide) ...[
            const SizedBox(height: 6),
            _SlideActionButton(
              icon: Icons.add_a_photo_rounded,
              label: 'Tarif Fotoğrafı Gönder',
              onPressed: () => RecipePhotoFeedbackSheet.show(context),
            ),
          ],
        ],
      ),
    );
  }
}

class _GuideBulletRow extends StatelessWidget {
  final String bullet;
  final Color accentColor;

  const _GuideBulletRow({required this.bullet, required this.accentColor});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: context.cardBorderColor),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.check_circle_rounded, size: 18, color: accentColor),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              bullet,
              style: TextStyle(
                color: context.textPrimaryColor,
                fontSize: 12.5,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SlideActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  const _SlideActionButton({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, size: 18),
        label: Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primaryEmerald,
          side: const BorderSide(color: AppColors.primaryEmerald),
          padding: const EdgeInsets.symmetric(vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }
}
