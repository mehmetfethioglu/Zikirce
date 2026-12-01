import 'package:flutter/material.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/layout/foldable_layout_info.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../providers/zikir_providers.dart';
import 'zikir_quick_settings_bar.dart';

class ZikirCounterToolbar extends StatelessWidget {
  final FoldableLayoutInfo layout;
  final Zikir currentZikir;
  final ZikirCounterState counterState;
  final ZikirCounterNotifier counterNotifier;
  final ZikirQuickSettingsState quickSettings;
  final ZikirQuickSettingsNotifier quickSettingsNotifier;
  final bool isQuickSettingsOpen;
  final bool isFocusMode;
  final String arabicFont;
  final Color headerPillBg;
  final AppThemeColors colors;
  final VoidCallback onOpenQuickSettings;
  final VoidCallback onCloseQuickSettings;
  final VoidCallback onResetQuickSettingsTimer;
  final VoidCallback onEnableFocusMode;
  final VoidCallback onSwitchZikir;
  final VoidCallback onEditZikir;

  const ZikirCounterToolbar({
    super.key,
    required this.layout,
    required this.currentZikir,
    required this.counterState,
    required this.counterNotifier,
    required this.quickSettings,
    required this.quickSettingsNotifier,
    required this.isQuickSettingsOpen,
    required this.isFocusMode,
    required this.arabicFont,
    required this.headerPillBg,
    required this.colors,
    required this.onOpenQuickSettings,
    required this.onCloseQuickSettings,
    required this.onResetQuickSettingsTimer,
    required this.onEnableFocusMode,
    required this.onSwitchZikir,
    required this.onEditZikir,
  });

  @override
  Widget build(BuildContext context) {
    final horizontalPad = layout.isNarrowCoverScreen ? 12.0 : 20.0;
    final bottomMargin = layout.useNavigationRail ? 8.0 : 12.0;

    return Container(
      height: 52,
      padding: EdgeInsets.symmetric(horizontal: horizontalPad),
      margin: EdgeInsets.only(bottom: bottomMargin),
      child: isQuickSettingsOpen
          ? ZikirQuickSettingsBar(
              currentZikir: currentZikir,
              counterState: counterState,
              counterNotifier: counterNotifier,
              quickSettings: quickSettings,
              quickSettingsNotifier: quickSettingsNotifier,
              isFocusMode: isFocusMode,
              arabicFont: arabicFont,
              headerPillBg: headerPillBg,
              colors: colors,
              onCloseQuickSettings: onCloseQuickSettings,
              onResetQuickSettingsTimer: onResetQuickSettingsTimer,
              onEnableFocusMode: onEnableFocusMode,
            )
          : _ZikirDefaultToolbarRow(
              currentZikirName: currentZikir.name,
              headerPillBg: headerPillBg,
              colors: colors,
              onOpenQuickSettings: onOpenQuickSettings,
              onSwitchZikir: onSwitchZikir,
              onEditZikir: onEditZikir,
            ),
    );
  }
}

class _ZikirDefaultToolbarRow extends StatelessWidget {
  final String currentZikirName;
  final Color headerPillBg;
  final AppThemeColors colors;
  final VoidCallback onOpenQuickSettings;
  final VoidCallback onSwitchZikir;
  final VoidCallback onEditZikir;

  const _ZikirDefaultToolbarRow({
    required this.currentZikirName,
    required this.headerPillBg,
    required this.colors,
    required this.onOpenQuickSettings,
    required this.onSwitchZikir,
    required this.onEditZikir,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        InkWell(
          onTap: onOpenQuickSettings,
          borderRadius: BorderRadius.circular(21),
          child: Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(color: headerPillBg, shape: BoxShape.circle),
            child: Icon(Icons.tune_rounded, size: 20, color: colors.secondaryText),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Center(
            child: InkWell(
              onTap: onSwitchZikir,
              borderRadius: BorderRadius.circular(20),
              child: Container(
                height: 40,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: headerPillBg,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        currentZikirName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15.0,
                          fontWeight: FontWeight.bold,
                          color: colors.secondaryText,
                        ),
                      ),
                    ),
                    const SizedBox(width: 2),
                    Icon(
                      Icons.arrow_drop_down_rounded,
                      size: 22,
                      color: colors.secondaryText,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        InkWell(
          onTap: onEditZikir,
          borderRadius: BorderRadius.circular(21),
          child: Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(color: headerPillBg, shape: BoxShape.circle),
            child: Icon(Icons.edit_rounded, size: 18, color: colors.secondaryText),
          ),
        ),
      ],
    );
  }
}
