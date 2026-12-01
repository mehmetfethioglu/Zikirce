import 'package:drift/drift.dart' hide Column;
import 'package:flutter/material.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/services/haptic_service.dart';
import '../../../../core/theme/app_theme_colors.dart';
import 'add_edit_zikir_sheet.dart';

/// Overflow menu for individual Zikir card actions (Transfer, Edit, Reset, Delete).
class ZikirActionMenu extends StatelessWidget {
  final Zikir zikir;
  final Future<void> Function(Insertable<Zikir>) onSaveEdit;
  final Future<void> Function() onResetCount;
  final Future<void> Function() onDelete;

  const ZikirActionMenu({
    super.key,
    required this.zikir,
    required this.onSaveEdit,
    required this.onResetCount,
    required this.onDelete,
  });

  Future<bool> _showConfirmDialog({
    required BuildContext context,
    required String title,
    required String message,
    required String confirmLabel,
    required String cancelLabel,
  }) async {
    final colors = context.colors;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: colors.cardBackground,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(title, style: TextStyle(color: colors.primaryText)),
        content: Text(message, style: TextStyle(color: colors.secondaryTextAlt)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(
              cancelLabel,
              style: TextStyle(color: colors.secondaryTextAlt),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade700,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
    return confirmed == true;
  }

  Future<void> _handleAction(BuildContext context, String action) async {
    final l10n = context.l10n;
    HapticService.selectionClick();
    if (action == 'transfer') {
      await AddEditZikirSheet.show(context, zikir: zikir, initialTabIndex: 1);
      return;
    }
    if (action == 'edit') {
      await AddEditZikirSheet.show(
        context,
        zikir: zikir,
        initialTabIndex: 0,
        onSave: onSaveEdit,
      );
      return;
    }
    if (action == 'reset') {
      final ok = await _showConfirmDialog(
        context: context,
        title: l10n.zikirPageReset,
        message: l10n.isTurkish
            ? "'${zikir.name}' sayacını sıfırlamak istiyor musunuz?"
            : "Do you want to reset the counter for '${zikir.name}'?",
        confirmLabel: l10n.zikirPageReset,
        cancelLabel: l10n.commonCancel,
      );
      if (ok) await onResetCount();
      return;
    }
    if (action == 'delete') {
      final ok = await _showConfirmDialog(
        context: context,
        title: l10n.commonDelete,
        message: l10n.isTurkish
            ? "'${zikir.name}' zikrini silmek istediğinize emin misiniz?"
            : "Are you sure you want to delete '${zikir.name}'?",
        confirmLabel: l10n.commonDelete,
        cancelLabel: l10n.commonCancel,
      );
      if (ok) await onDelete();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;

    return PopupMenuButton<String>(
      icon: Icon(Icons.more_horiz_rounded, size: 20, color: colors.tertiaryText),
      color: colors.cardBackground,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: colors.borderStroke),
      ),
      onSelected: (action) => _handleAction(context, action),
      itemBuilder: (_) => [
        PopupMenuItem(
          value: 'transfer',
          child: Row(
            children: [
              Icon(Icons.archive_outlined, size: 18, color: colors.accent),
              const SizedBox(width: 10),
              Text(
                l10n.addZikirImportTitle,
                style: TextStyle(color: colors.primaryText, fontSize: 13),
              ),
            ],
          ),
        ),
        PopupMenuItem(
          value: 'edit',
          child: Row(
            children: [
              Icon(Icons.edit_outlined, size: 18, color: colors.secondaryText),
              const SizedBox(width: 10),
              Text(
                l10n.commonEdit,
                style: TextStyle(color: colors.primaryText, fontSize: 13),
              ),
            ],
          ),
        ),
        PopupMenuItem(
          value: 'reset',
          child: Row(
            children: [
              Icon(Icons.replay_rounded, size: 18, color: Colors.orange.shade700),
              const SizedBox(width: 10),
              Text(
                l10n.zikirPageReset,
                style: TextStyle(color: colors.primaryText, fontSize: 13),
              ),
            ],
          ),
        ),
        PopupMenuItem(
          value: 'delete',
          child: Row(
            children: [
              Icon(
                Icons.delete_outline_rounded,
                size: 18,
                color: Colors.red.shade700,
              ),
              const SizedBox(width: 10),
              Text(
                l10n.commonDelete,
                style: TextStyle(color: Colors.red.shade700, fontSize: 13),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
