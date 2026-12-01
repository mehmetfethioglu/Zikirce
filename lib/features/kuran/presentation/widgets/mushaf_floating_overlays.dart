import 'package:flutter/material.dart';
import '../../../../core/services/haptic_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../data/tilavet_secdesi_data.dart';
import 'desktop_mushaf_nav_button.dart';
import 'tilavet_secdesi_debt_reminder_banner.dart';
import 'tilavet_secdesi_floating_banner.dart';
import 'tilavet_secdesi_guide_sheet.dart';

class MushafSecdeTopBanner extends StatelessWidget {
  final TilavetSecdeItem? activeSecdeItem;
  final bool showSecdePageBanner;
  final bool showDebtBanner;
  final int tilavetDebt;
  final double horizontalPadding;
  final VoidCallback onDismissSecdeBanner;
  final VoidCallback onDismissDebtBanner;

  const MushafSecdeTopBanner({
    super.key,
    required this.activeSecdeItem,
    required this.showSecdePageBanner,
    required this.showDebtBanner,
    required this.tilavetDebt,
    required this.horizontalPadding,
    required this.onDismissSecdeBanner,
    required this.onDismissDebtBanner,
  });

  @override
  Widget build(BuildContext context) {
    final bannerPad = EdgeInsets.fromLTRB(horizontalPadding, 0, horizontalPadding, 6);
    return AnimatedSize(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      child: showSecdePageBanner && activeSecdeItem != null
          ? TilavetSecdesiFloatingBanner(
              key: ValueKey('mushaf_secde_banner_${activeSecdeItem!.no}'),
              secdeItem: activeSecdeItem!,
              padding: bannerPad,
              onDismiss: onDismissSecdeBanner,
            )
          : (showDebtBanner
              ? TilavetSecdesiDebtReminderBanner(
                  debtCount: tilavetDebt,
                  padding: bannerPad,
                  onOpenGuide: () => TilavetSecdesiGuideSheet.show(context),
                  onDismiss: onDismissDebtBanner,
                )
              : const SizedBox.shrink()),
    );
  }
}

class MushafSurahReadFloatingButton extends StatelessWidget {
  final String surahName;
  final bool isMarkedAsRead;
  final bool isAudioActive;
  final VoidCallback onMarkSurahRead;

  const MushafSurahReadFloatingButton({
    super.key,
    required this.surahName,
    required this.isMarkedAsRead,
    required this.isAudioActive,
    required this.onMarkSurahRead,
  });

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: 20,
      right: 20,
      bottom: isAudioActive ? 84 : 20,
      child: SafeArea(
        top: false,
        child: AnimatedOpacity(
          opacity: 1.0,
          duration: const Duration(milliseconds: 300),
          child: Container(
            decoration: BoxDecoration(
              gradient: isMarkedAsRead
                  ? const LinearGradient(
                      colors: [Color(0xFF0F766E), Color(0xFF047857)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    )
                  : const LinearGradient(
                      colors: [Color(0xFF0D4335), Color(0xFF156651)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: isMarkedAsRead
                    ? const Color(0xFF34D399)
                    : const Color(0xFFD4AF37),
                width: 1.2,
              ),
              boxShadow: [
                BoxShadow(
                  color: (isMarkedAsRead
                          ? const Color(0xFF0F766E)
                          : const Color(0xFF0D4335))
                      .withValues(alpha: 0.45),
                  blurRadius: 16,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () {
                  if (!isMarkedAsRead) {
                    onMarkSurahRead();
                  } else {
                    HapticService.tapClick();
                  }
                },
                borderRadius: BorderRadius.circular(24),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        isMarkedAsRead ? '✓' : '✨',
                        style: const TextStyle(fontSize: 18, color: Colors.white),
                      ),
                      const SizedBox(width: 10),
                      Flexible(
                        child: Text(
                          isMarkedAsRead
                              ? '$surahName Sûresi Okundu'
                              : '$surahName Sûresini Okudum',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15.5,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ),
                      if (!isMarkedAsRead) ...[
                        const SizedBox(width: 8),
                        const Icon(
                          Icons.check_circle_rounded,
                          color: AppColors.gold300,
                          size: 20,
                        ),
                      ],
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

class MushafEndHatimDuaButton extends StatelessWidget {
  final bool hasActiveHatim;
  final bool hasCompletedActiveHatimInSession;
  final bool isAudioActive;
  final VoidCallback onTap;

  const MushafEndHatimDuaButton({
    super.key,
    required this.hasActiveHatim,
    required this.hasCompletedActiveHatimInSession,
    required this.isAudioActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final label = hasActiveHatim
        ? (hasCompletedActiveHatimInSession
            ? 'Hatim Tamamlandı • Hatim Duasını Oku'
            : 'Hatmi Bitir ve Hatim Duası Oku')
        : 'Matbû Kur’ân Hatim Duasını Oku';

    return Positioned(
      left: 20,
      right: 20,
      bottom: isAudioActive ? 84 : 20,
      child: SafeArea(
        top: false,
        child: Container(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF165241), Color(0xFF0C2E24)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: const Color(0xFFD4AF37), width: 1.4),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF165241).withValues(alpha: 0.5),
                blurRadius: 16,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(24),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text('🤲', style: TextStyle(fontSize: 19)),
                    const SizedBox(width: 10),
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.2,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Icon(
                      Icons.auto_awesome_rounded,
                      color: AppColors.gold300,
                      size: 19,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class MushafDesktopNavButtonOverlay extends StatelessWidget {
  final bool isNext;
  final bool isAudioActive;
  final bool isDark;
  final VoidCallback onPressed;

  const MushafDesktopNavButtonOverlay({
    super.key,
    required this.isNext,
    required this.isAudioActive,
    required this.isDark,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: isNext ? 14 : null,
      right: isNext ? null : 14,
      top: 0,
      bottom: isAudioActive ? 74 : 0,
      child: Center(
        child: Semantics(
          button: true,
          label: isNext ? 'Sonraki Sayfa' : 'Önceki Sayfa',
          child: DesktopMushafNavButton(
            icon: isNext
                ? Icons.chevron_left_rounded
                : Icons.chevron_right_rounded,
            tooltip: isNext
                ? 'Sonraki Sayfa (Sol Ok)'
                : 'Önceki Sayfa (Sağ Ok)',
            onPressed: onPressed,
            isDark: isDark,
          ),
        ),
      ),
    );
  }
}
