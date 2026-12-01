import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/services/friday_greeting_service.dart';
import '../../../../core/services/haptic_service.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../../settings/presentation/screens/settings_about_support_page.dart';

/// Cuma günleri ilk girişte açılan modern Hayırlı Cumalar & geri bildirim davet penceresi.
class FridayGreetingDialog extends StatelessWidget {
  const FridayGreetingDialog({super.key});

  static Future<bool?> show(BuildContext context) {
    return showGeneralDialog<bool>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'FridayGreeting',
      barrierColor: Colors.black.withValues(alpha: 0.65),
      transitionDuration: const Duration(milliseconds: 260),
      pageBuilder: (_, __, ___) => const FridayGreetingDialog(),
      transitionBuilder: (context, anim, _, child) => ScaleTransition(
        scale: CurvedAnimation(parent: anim, curve: Curves.easeOutBack),
        child: FadeTransition(opacity: anim, child: child),
      ),
    );
  }

  static Future<bool> showIfNeeded(
    BuildContext context, {
    DateTime? now,
    SharedPreferences? prefsOverride,
  }) async {
    final shouldShow = await FridayGreetingService.tryClaimToday(
      now: now,
      prefsOverride: prefsOverride,
    );
    if (!shouldShow || !context.mounted) return false;

    final openFeedback = await show(context);
    if (openFeedback == true && context.mounted) {
      final router = GoRouter.maybeOf(context);
      if (router != null) {
        router.push('/feedback');
      } else {
        await Navigator.of(context, rootNavigator: true).push<void>(
          MaterialPageRoute<void>(
            builder: (_) => const SettingsAboutSupportPage(
              initialExpandFeedback: true,
            ),
          ),
        );
      }
      return true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isTr = context.l10n.isTurkish;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final maxH = MediaQuery.sizeOf(context).height * 0.88;

    return SafeArea(
      child: Center(
        child: Material(
          color: Colors.transparent,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: 370, maxHeight: maxH),
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              decoration: BoxDecoration(
                color: colors.cardBackground,
                borderRadius: BorderRadius.circular(28),
                border: Border.all(
                  color: colors.accent.withValues(alpha: isDark ? 0.35 : 0.25),
                  width: 1.2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: isDark ? 0.45 : 0.22),
                    blurRadius: 28,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(28),
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _FridayHeaderBanner(isTr: isTr),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              isTr ? 'Hayırlı Cumalar' : 'Jumu\'ah Mubarak',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 21,
                                fontWeight: FontWeight.w800,
                                color: colors.primaryText,
                                letterSpacing: -0.3,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              isTr
                                  ? 'Cumanız mübarek olsun. Dualarınızın kabul, gönlünüzün huzurla dolmasını dileriz.'
                                  : 'May your Friday be filled with peace, barakah, and accepted prayers.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13,
                                height: 1.4,
                                color: colors.secondaryText,
                              ),
                            ),
                            const SizedBox(height: 12),
                            _FridayFeedbackInviteCard(colors: colors, isTr: isTr),
                            const SizedBox(height: 14),
                            _FridayDialogActions(colors: colors, isTr: isTr),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FridayHeaderBanner extends StatelessWidget {
  final bool isTr;

  const _FridayHeaderBanner({required this.isTr});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 10, 10, 14),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF065F46), Color(0xFF0F766E), Color(0xFF115E59)],
        ),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            top: 0,
            right: 0,
            child: IconButton(
              onPressed: () => Navigator.of(context).pop(false),
              icon: const Icon(Icons.close_rounded, color: Colors.white70),
              tooltip: isTr ? 'Kapat' : 'Close',
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFD4AF37).withValues(alpha: 0.22),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: const Color(0xFFFDE68A).withValues(alpha: 0.45),
                  ),
                ),
                child: Text(
                  isTr ? '✨ MÜBAREK CUMA' : '✨ BLESSED FRIDAY',
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.0,
                    color: Color(0xFFFEF3C7),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.14),
                  border: Border.all(
                    color: const Color(0xFFFDE68A).withValues(alpha: 0.55),
                    width: 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFD4AF37).withValues(alpha: 0.28),
                      blurRadius: 16,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.mosque_rounded,
                  color: Color(0xFFFEF3C7),
                  size: 28,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FridayFeedbackInviteCard extends StatelessWidget {
  final AppThemeColors colors;
  final bool isTr;

  const _FridayFeedbackInviteCard({required this.colors, required this.isTr});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.accent.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.accent.withValues(alpha: 0.28)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: colors.accent.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(
              Icons.tips_and_updates_rounded,
              color: colors.accent,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isTr
                      ? 'Zikirce\'yi Birlikte Geliştirelim'
                      : 'Help Us Improve Zikirce',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.bold,
                    color: colors.primaryText,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  isTr
                      ? 'Uygulamamızı daha faydalı hâle getirmek için fikir, öneri ve tavsiyelerinizi geri bildirim panelinden bizimle paylaşabilirsiniz.'
                      : 'Share your ideas and suggestions via the feedback panel to help us make Zikirce even better.',
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.4,
                    color: colors.secondaryText,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FridayDialogActions extends StatelessWidget {
  final AppThemeColors colors;
  final bool isTr;

  const _FridayDialogActions({required this.colors, required this.isTr});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ElevatedButton.icon(
          key: const Key('friday_greeting_feedback_btn'),
          onPressed: () {
            HapticService.selectionClick();
            Navigator.of(context).pop(true);
          },
          icon: const Icon(Icons.rate_review_rounded, size: 19),
          label: Text(
            isTr
                ? 'Tavsiye & Geri Bildirim Gönder'
                : 'Share Feedback & Suggestions',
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
        const SizedBox(height: 6),
        TextButton(
          key: const Key('friday_greeting_dismiss_btn'),
          onPressed: () => Navigator.of(context).pop(false),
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
