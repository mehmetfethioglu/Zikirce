import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/providers/database_provider.dart';
import '../../../../core/services/widget_sync_service.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../widgets/widget_preview_catalog_list.dart';

/// Zikirce ana ekran widget'larını önizleyen ve tek tıkla senkronize eden ince ekran.
class WidgetsPreviewScreen extends ConsumerStatefulWidget {
  const WidgetsPreviewScreen({super.key});

  @override
  ConsumerState<WidgetsPreviewScreen> createState() =>
      _WidgetsPreviewScreenState();
}

class _WidgetsPreviewScreenState extends ConsumerState<WidgetsPreviewScreen> {
  bool _isSyncing = false;

  Future<void> _handleSync() async {
    setState(() => _isSyncing = true);
    final db = ref.read(databaseProvider);
    await WidgetSyncService.syncAll(db);
    if (!mounted) return;
    setState(() => _isSyncing = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          context.l10n.isTurkish
              ? 'Tüm ana ekran widget\'ları başarıyla güncellendi!'
              : 'All home screen widgets updated successfully!',
        ),
        backgroundColor: const Color(0xFF10B981),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: colors.pageBackground,
      appBar: AppBar(
        title: Text(
          l10n.isTurkish ? 'Ana Ekran Widget\'ları' : 'Home Screen Widgets',
          style: TextStyle(
            color: colors.primaryText,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: colors.pageBackground,
        elevation: 0,
        iconTheme: IconThemeData(color: colors.primaryText),
        actions: [
          IconButton(
            icon: _isSyncing
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Color(0xFFD4A574),
                    ),
                  )
                : const Icon(Icons.sync_rounded),
            tooltip:
                l10n.isTurkish ? 'Widget\'ları Senkronize Et' : 'Sync Widgets',
            onPressed: _isSyncing ? null : _handleSync,
          ),
        ],
      ),
      body: WidgetPreviewCatalogList(
        colors: colors,
        l10n: l10n,
        isDark: isDark,
      ),
    );
  }
}
