import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../../core/localization/app_localizations.dart';
import '../../../../../core/services/haptic_service.dart';
import '../../../../../core/theme/app_theme_colors.dart';
import '../../../domain/home_quick_card_id.dart';
import '../../../providers/home_quick_cards_provider.dart';
import 'home_quick_cards_customize_rows.dart';

/// Bottom sheet allowing the user to add, remove, reorder, or reset home quick cards.
class HomeQuickCardsCustomizeSheet extends ConsumerWidget {
  const HomeQuickCardsCustomizeSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const HomeQuickCardsCustomizeSheet(),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final isTr = context.l10n.isTurkish;
    final selected = ref.watch(homeQuickCardsProvider);
    final notifier = ref.read(homeQuickCardsProvider.notifier);
    final available = HomeQuickCardId.values
        .where((id) => !selected.contains(id))
        .toList(growable: false);
    final maxHeight = MediaQuery.sizeOf(context).height * 0.82;
    final canRemove = selected.length > HomeQuickCardId.minSelectedCount;

    return Container(
      constraints: BoxConstraints(maxHeight: maxHeight),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      decoration: BoxDecoration(
        color: colors.bottomSheetBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        bottom: true,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: colors.borderStroke,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Text(
                    isTr ? 'Hızlı Kartları Özelleştir' : 'Customize Quick Cards',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: colors.primaryText,
                    ),
                  ),
                ),
                TextButton.icon(
                  key: const Key('home_quick_cards_reset_btn'),
                  onPressed: () {
                    HapticService.selectionClick();
                    notifier.resetToDefaults();
                  },
                  icon: Icon(
                    Icons.restart_alt_rounded,
                    size: 16,
                    color: colors.accent,
                  ),
                  label: Text(
                    isTr ? 'Varsayılan' : 'Reset',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.bold,
                      color: colors.accent,
                    ),
                  ),
                ),
              ],
            ),
            Text(
              isTr
                  ? 'Ana ekranda yatayda 3 kart görünür. Kart ekleyip çıkarabilir veya sırasını değiştirebilirsiniz.'
                  : '3 cards fit horizontally on Home. Add, remove, or reorder cards.',
              style: TextStyle(fontSize: 12, color: colors.secondaryTextAlt),
            ),
            const SizedBox(height: 14),
            Flexible(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _SectionLabel(
                      text: isTr
                          ? 'Aktif Kartlar (${selected.length})'
                          : 'Active Cards (${selected.length})',
                      color: colors.secondaryTextAlt,
                    ),
                    const SizedBox(height: 8),
                    ReorderableListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      buildDefaultDragHandles: false,
                      itemCount: selected.length,
                      onReorderItem: notifier.reorderItem,
                      proxyDecorator: (child, index, animation) => Material(
                        color: Colors.transparent,
                        elevation: 4,
                        borderRadius: BorderRadius.circular(16),
                        child: child,
                      ),
                      itemBuilder: (context, index) {
                        final id = selected[index];
                        return ActiveQuickCardRow(
                          key: ValueKey('active_quick_card_${id.storageKey}'),
                          id: id,
                          index: index,
                          canRemove: canRemove,
                          isTr: isTr,
                          colors: colors,
                          onRemove: () {
                            HapticService.lightImpact();
                            notifier.toggleCard(id);
                          },
                        );
                      },
                    ),
                    if (available.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      _SectionLabel(
                        text: isTr ? 'Eklenebilir Kartlar' : 'Available Cards',
                        color: colors.secondaryTextAlt,
                      ),
                      const SizedBox(height: 8),
                      for (final id in available)
                        AvailableQuickCardRow(
                          key: ValueKey('available_quick_card_${id.storageKey}'),
                          id: id,
                          isTr: isTr,
                          colors: colors,
                          onAdd: () {
                            HapticService.lightImpact();
                            notifier.toggleCard(id);
                          },
                        ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(),
              style: FilledButton.styleFrom(
                backgroundColor: colors.accent,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: Text(
                isTr ? 'Tamam' : 'Done',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  final Color color;

  const _SectionLabel({required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        color: color,
        letterSpacing: 0.2,
      ),
    );
  }
}
