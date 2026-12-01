import 'package:flutter/material.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/services/haptic_service.dart';
import '../../../../core/theme/app_theme_colors.dart';

class AddEditZikirSheetHeader extends StatelessWidget {
  final AppThemeColors colors;
  final AppLocalizations l10n;
  final bool isEditMode;
  final int activeTabIndex;
  final VoidCallback onClose;

  const AddEditZikirSheetHeader({
    super.key,
    required this.colors,
    required this.l10n,
    required this.isEditMode,
    required this.activeTabIndex,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final title = isEditMode
        ? (l10n.isTurkish ? 'Zikri Düzenle' : 'Edit Dhikr')
        : (activeTabIndex == 0
            ? l10n.addZikirNewTitle
            : l10n.addZikirImportTitle);
    final subtitle = isEditMode
        ? (l10n.isTurkish
            ? 'Zikir bilgilerini güncelleyin'
            : 'Update dhikr details')
        : (activeTabIndex == 0
            ? (l10n.isTurkish
                ? 'Kendi zikirlerinizi oluşturun'
                : 'Create your custom dhikrs')
            : (l10n.isTurkish
                ? 'Çekilmiş zikirlerinizi sisteme dahil edin'
                : 'Add recited counts to your total'));

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Center(
          child: Container(
            width: 42,
            height: 4,
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: colors.borderStroke,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: colors.accent.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              alignment: Alignment.center,
              child: Text(
                activeTabIndex == 0 ? '📿' : '📥',
                style: const TextStyle(fontSize: 20),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: colors.primaryText,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: colors.secondaryTextAlt,
                    ),
                  ),
                ],
              ),
            ),
            InkWell(
              onTap: onClose,
              borderRadius: BorderRadius.circular(20),
              child: Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: colors.pageBackground,
                  shape: BoxShape.circle,
                  border: Border.all(color: colors.borderStroke),
                ),
                child: Icon(
                  Icons.close_rounded,
                  size: 18,
                  color: colors.secondaryText,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class AddEditZikirTabSwitcher extends StatelessWidget {
  final AppThemeColors colors;
  final AppLocalizations l10n;
  final int activeTabIndex;
  final ValueChanged<int> onSelectTab;

  const AddEditZikirTabSwitcher({
    super.key,
    required this.colors,
    required this.l10n,
    required this.activeTabIndex,
    required this.onSelectTab,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 42,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: colors.pageBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.borderStroke),
      ),
      child: Row(
        children: [
          Expanded(
            child: _TabSwitcherSegment(
              label: l10n.addZikirNewTitle,
              isSelected: activeTabIndex == 0,
              colors: colors,
              onTap: () => onSelectTab(0),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: _TabSwitcherSegment(
              label: l10n.addZikirImportTitle,
              isSelected: activeTabIndex == 1,
              colors: colors,
              onTap: () => onSelectTab(1),
            ),
          ),
        ],
      ),
    );
  }
}

class _TabSwitcherSegment extends StatelessWidget {
  final String label;
  final bool isSelected;
  final AppThemeColors colors;
  final VoidCallback onTap;

  const _TabSwitcherSegment({
    required this.label,
    required this.isSelected,
    required this.colors,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        HapticService.selectionClick();
        onTap();
      },
      child: Container(
        decoration: BoxDecoration(
          color: isSelected ? colors.accent : Colors.transparent,
          borderRadius: BorderRadius.circular(11),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: colors.accent.withValues(alpha: 0.3),
                    blurRadius: 4,
                    offset: const Offset(0, 1),
                  ),
                ]
              : null,
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            color: isSelected ? Colors.white : colors.secondaryTextAlt,
          ),
        ),
      ),
    );
  }
}

class AddEditZikirActionRow extends StatelessWidget {
  final AppThemeColors colors;
  final String cancelLabel;
  final String primaryLabel;
  final VoidCallback onCancel;
  final VoidCallback onPrimaryAction;

  const AddEditZikirActionRow({
    super.key,
    required this.colors,
    required this.cancelLabel,
    required this.primaryLabel,
    required this.onCancel,
    required this.onPrimaryAction,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: SizedBox(
            height: 48,
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: colors.borderStroke),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                foregroundColor: colors.primaryText,
              ),
              onPressed: onCancel,
              child: Text(
                cancelLabel,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: SizedBox(
            height: 48,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: colors.accent,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              onPressed: onPrimaryAction,
              child: Text(
                primaryLabel,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
