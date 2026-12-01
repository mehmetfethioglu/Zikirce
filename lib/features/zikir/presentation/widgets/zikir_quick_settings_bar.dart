import 'package:flutter/material.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/database/zikir_seed_data.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../providers/zikir_providers.dart';
import 'zikir_share_card_widget.dart';
import 'zikir_share_preview_modal.dart';

class ZikirQuickSettingsBar extends StatelessWidget {
  final Zikir currentZikir;
  final ZikirCounterState counterState;
  final ZikirCounterNotifier counterNotifier;
  final ZikirQuickSettingsState quickSettings;
  final ZikirQuickSettingsNotifier quickSettingsNotifier;
  final bool isFocusMode;
  final String arabicFont;
  final Color headerPillBg;
  final AppThemeColors colors;
  final VoidCallback onCloseQuickSettings;
  final VoidCallback onResetQuickSettingsTimer;
  final VoidCallback onEnableFocusMode;

  const ZikirQuickSettingsBar({
    super.key,
    required this.currentZikir,
    required this.counterState,
    required this.counterNotifier,
    required this.quickSettings,
    required this.quickSettingsNotifier,
    required this.isFocusMode,
    required this.arabicFont,
    required this.headerPillBg,
    required this.colors,
    required this.onCloseQuickSettings,
    required this.onResetQuickSettingsTimer,
    required this.onEnableFocusMode,
  });

  void _openSharePreview(BuildContext context) {
    onResetQuickSettingsTimer();
    final virtue = ZikirSeedData.getVirtueForZikir(
      currentZikir.name,
      arabic: currentZikir.arabic,
    );
    ZikirSharePreviewModal.show(
      context: context,
      zikirName: currentZikir.name,
      arabicText: currentZikir.arabic,
      virtue: virtue,
      category: currentZikir.category,
      currentCount: counterState.currentCount,
      targetCount: currentZikir.target,
      totalCount: counterState.totalCount,
      arabicFontFamily: arabicFont,
      initialTheme: ZikirShareThemeData.themeForGoalOrTask(
        category: currentZikir.category,
        goalType: 'zikir',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final toggleSize = constraints.maxWidth < 310 ? 30.0 : 36.0;
        final iconSize = constraints.maxWidth < 310 ? 15.5 : 18.0;
        return Container(
          height: 46,
          decoration: BoxDecoration(
            color: headerPillBg,
            borderRadius: BorderRadius.circular(23),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _ToolbarSettingToggle(
                icon: quickSettings.isSoundEnabled
                    ? Icons.volume_up_rounded
                    : Icons.volume_off_rounded,
                isActive: quickSettings.isSoundEnabled,
                onTap: () {
                  onResetQuickSettingsTimer();
                  quickSettingsNotifier.toggleSound();
                },
                activeBg: colors.accent,
                size: toggleSize,
                iconSize: iconSize,
              ),
              _ToolbarSettingToggle(
                icon: quickSettings.isVibrationEnabled
                    ? Icons.vibration_rounded
                    : Icons.smartphone_rounded,
                isActive: quickSettings.isVibrationEnabled,
                onTap: () {
                  onResetQuickSettingsTimer();
                  quickSettingsNotifier.toggleVibration();
                },
                activeBg: colors.accent,
                size: toggleSize,
                iconSize: iconSize,
              ),
              _ToolbarSettingToggle(
                icon: Icons.all_inclusive_rounded,
                isActive: quickSettings.isInfiniteMode,
                onTap: () async {
                  onResetQuickSettingsTimer();
                  final wasInfinite = quickSettings.isInfiniteMode;
                  await quickSettingsNotifier.toggleInfiniteMode();
                  if (wasInfinite) await counterNotifier.onExitInfiniteMode();
                },
                activeBg: colors.accent,
                size: toggleSize,
                iconSize: iconSize,
              ),
              _ToolbarSettingToggle(
                icon: Icons.nightlight_round,
                isActive: isFocusMode,
                onTap: onEnableFocusMode,
                activeBg: colors.accent,
                size: toggleSize,
                iconSize: iconSize,
              ),
              _ToolbarSettingToggle(
                icon: Icons.share_rounded,
                isActive: false,
                onTap: () => _openSharePreview(context),
                activeBg: colors.accent,
                size: toggleSize,
                iconSize: iconSize,
              ),
              _ToolbarSettingToggle(
                icon: Icons.refresh_rounded,
                isActive: false,
                onTap: () {
                  onResetQuickSettingsTimer();
                  counterNotifier.reset();
                },
                activeBg: colors.accent,
                size: toggleSize,
                iconSize: iconSize,
              ),
              _ToolbarSettingToggle(
                icon: Icons.close_rounded,
                isActive: false,
                onTap: onCloseQuickSettings,
                activeBg: colors.accent,
                size: toggleSize,
                iconSize: iconSize,
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ToolbarSettingToggle extends StatelessWidget {
  final IconData icon;
  final bool isActive;
  final VoidCallback onTap;
  final Color activeBg;
  final double size;
  final double iconSize;

  const _ToolbarSettingToggle({
    required this.icon,
    required this.isActive,
    required this.onTap,
    required this.activeBg,
    required this.size,
    required this.iconSize,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(size * 0.5),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: isActive ? activeBg : Colors.transparent,
          shape: BoxShape.circle,
        ),
        child: Icon(
          icon,
          size: iconSize,
          color: isActive ? Colors.white : context.colors.secondaryTextAlt,
        ),
      ),
    );
  }
}
