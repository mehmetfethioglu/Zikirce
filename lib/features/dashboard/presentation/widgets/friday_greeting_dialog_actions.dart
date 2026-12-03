import 'package:flutter/material.dart';

import '../../../../core/services/haptic_service.dart';
import '../../../../core/theme/app_theme_colors.dart';

/// Cuma karşılama penceresindeki kullanıcı aksiyonları.
enum FridayGreetingAction {
  dismiss,
  feedback,
  shareCard,
}

/// Cuma karşılama penceresinin alt aksiyon butonları (Kart Paylaş / Geri Bildirim / Kapat).
class FridayGreetingDialogActions extends StatelessWidget {
  final AppThemeColors colors;
  final bool isTr;

  const FridayGreetingDialogActions({
    super.key,
    required this.colors,
    required this.isTr,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ElevatedButton.icon(
          key: const Key('friday_greeting_share_card_btn'),
          onPressed: () {
            HapticService.selectionClick();
            Navigator.of(context).pop(FridayGreetingAction.shareCard);
          },
          icon: const Icon(Icons.share_rounded, size: 19),
          label: Text(
            isTr ? 'Hayırlı Cumalar Kartı Paylaş' : 'Share Jumu\'ah Card',
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: colors.accent,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            elevation: 2,
          ),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          key: const Key('friday_greeting_feedback_btn'),
          onPressed: () {
            HapticService.selectionClick();
            Navigator.of(context).pop(FridayGreetingAction.feedback);
          },
          icon: const Icon(Icons.rate_review_rounded, size: 18),
          label: Text(
            isTr
                ? 'Tavsiye & Geri Bildirim Gönder'
                : 'Share Feedback & Suggestions',
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
          ),
          style: OutlinedButton.styleFrom(
            foregroundColor: colors.primaryText,
            side: BorderSide(color: colors.accent.withValues(alpha: 0.45)),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
        ),
        const SizedBox(height: 4),
        TextButton(
          key: const Key('friday_greeting_dismiss_btn'),
          onPressed: () =>
              Navigator.of(context).pop(FridayGreetingAction.dismiss),
          style: TextButton.styleFrom(
            foregroundColor: colors.secondaryTextAlt,
            padding: const EdgeInsets.symmetric(vertical: 10),
          ),
          child: Text(
            isTr ? 'Daha Sonra' : 'Maybe Later',
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
          ),
        ),
      ],
    );
  }
}
