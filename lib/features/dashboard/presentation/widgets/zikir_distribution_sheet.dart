import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/services/haptic_service.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../../gamification/providers/gamification_providers.dart';
import '../../providers/dashboard_providers.dart';
import 'zikir_distribution_donut_panel.dart';
import 'zikir_distribution_list_section.dart';

class ZikirDistributionSheet extends ConsumerStatefulWidget {
  const ZikirDistributionSheet({super.key});

  static Future<void> show(BuildContext context) {
    HapticService.selectionClick();
    return showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const ZikirDistributionSheet(),
    );
  }

  @override
  ConsumerState<ZikirDistributionSheet> createState() =>
      _ZikirDistributionSheetState();
}

class _ZikirDistributionSheetState
    extends ConsumerState<ZikirDistributionSheet> {
  int? _selectedIndex;

  void _toggleSelection(int index) {
    HapticService.selectionClick();
    setState(() {
      _selectedIndex = (_selectedIndex == index) ? null : index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final distributionItems = ref.watch(zikirDistributionProvider);
    final totalZikir = ref.watch(totalZikirCountProvider).valueOrNull ?? 0;

    final selectedItem = (_selectedIndex != null &&
            _selectedIndex! >= 0 &&
            _selectedIndex! < distributionItems.length)
        ? distributionItems[_selectedIndex!]
        : (distributionItems.isNotEmpty ? distributionItems.first : null);

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.86,
      ),
      decoration: BoxDecoration(
        color: colors.bottomSheetBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.25),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        bottom: true,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ZikirDistributionHeader(
              totalZikir: totalZikir,
              itemCount: distributionItems.length,
              onClose: () => Navigator.of(context).pop(),
            ),
            const Divider(height: 1, thickness: 0.5),
            Flexible(
              child: distributionItems.isEmpty
                  ? ZikirDistributionEmptyState(
                      onStartDhikr: () => Navigator.of(context).pop(),
                    )
                  : ListView(
                      shrinkWrap: true,
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                      children: [
                        ZikirDistributionDonutPanel(
                          items: distributionItems,
                          selectedIndex: _selectedIndex,
                          selectedItem: selectedItem,
                          totalZikir: totalZikir,
                          isDark: isDark,
                        ),
                        const SizedBox(height: 8),
                        ZikirDistributionLegendList(
                          items: distributionItems,
                          selectedIndex: _selectedIndex,
                          onItemTap: _toggleSelection,
                        ),
                      ],
                    ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
              child: SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: colors.accent,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    l10n.bismillahClose,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
