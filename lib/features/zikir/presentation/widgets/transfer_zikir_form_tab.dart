import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/services/haptic_service.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../../kuran/providers/kuran_providers.dart';
import '../../../settings/providers/settings_provider.dart';
import 'zikir_form_shared_widgets.dart';

class TransferZikirFormTab extends ConsumerWidget {
  final AppThemeColors colors;
  final AppLocalizations l10n;
  final AsyncValue<List<Zikir>> zikirsAsync;
  final Zikir? selectedZikir;
  final TextEditingController amountController;
  final List<int> quickTransferAmounts;
  final ValueChanged<Zikir> onSelectZikir;
  final ValueChanged<int> onQuickIncrement;
  final VoidCallback onClearAmount;
  final VoidCallback onAmountChanged;

  const TransferZikirFormTab({
    super.key,
    required this.colors,
    required this.l10n,
    required this.zikirsAsync,
    required this.selectedZikir,
    required this.amountController,
    required this.quickTransferAmounts,
    required this.onSelectZikir,
    required this.onQuickIncrement,
    required this.onClearAmount,
    required this.onAmountChanged,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return zikirsAsync.when(
      data: (zikirList) {
        if (zikirList.isEmpty) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Center(
              child: Text(
                l10n.isTurkish
                    ? 'Kayıtlı zikir bulunamadı.'
                    : 'No saved dhikrs found.',
                style: TextStyle(color: colors.secondaryTextAlt),
              ),
            ),
          );
        }
        final currentSelection = zikirList.firstWhere(
          (z) => z.id == selectedZikir?.id,
          orElse: () => zikirList.first,
        );
        return _TransferZikirFormContent(
          colors: colors,
          l10n: l10n,
          zikirList: zikirList,
          currentSelection: currentSelection,
          amountController: amountController,
          quickTransferAmounts: quickTransferAmounts,
          arabicFont: ref.watch(arabicFontFamilyProvider),
          isBoldArabic: ref.watch(isBoldArabicProvider),
          onSelectZikir: onSelectZikir,
          onQuickIncrement: onQuickIncrement,
          onClearAmount: onClearAmount,
          onAmountChanged: onAmountChanged,
        );
      },
      loading: () => const Center(
        child: Padding(
          padding: EdgeInsets.all(24.0),
          child: CircularProgressIndicator(),
        ),
      ),
      error: (err, _) =>
          Text('Hata: $err', style: TextStyle(color: colors.secondaryTextAlt)),
    );
  }
}

class _TransferZikirFormContent extends StatelessWidget {
  final AppThemeColors colors;
  final AppLocalizations l10n;
  final List<Zikir> zikirList;
  final Zikir currentSelection;
  final TextEditingController amountController;
  final List<int> quickTransferAmounts;
  final String arabicFont;
  final bool isBoldArabic;
  final ValueChanged<Zikir> onSelectZikir;
  final ValueChanged<int> onQuickIncrement;
  final VoidCallback onClearAmount;
  final VoidCallback onAmountChanged;

  const _TransferZikirFormContent({
    required this.colors,
    required this.l10n,
    required this.zikirList,
    required this.currentSelection,
    required this.amountController,
    required this.quickTransferAmounts,
    required this.arabicFont,
    required this.isBoldArabic,
    required this.onSelectZikir,
    required this.onQuickIncrement,
    required this.onClearAmount,
    required this.onAmountChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ZikirFormLabel(text: l10n.addZikirSelectDhikr, colors: colors),
        const SizedBox(height: 6),
        DropdownButtonFormField<int>(
          initialValue: currentSelection.id,
          dropdownColor: colors.cardBackground,
          isExpanded: true,
          style: TextStyle(color: colors.primaryText, fontSize: 14),
          decoration: zikirSheetFieldDecoration(
            colors: colors,
            icon: Icons.touch_app_rounded,
            verticalPadding: 10,
          ),
          items: zikirList
              .map(
                (z) => DropdownMenuItem<int>(
                  value: z.id,
                  child: Text(
                    '${z.name} (${z.category})',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              )
              .toList(),
          onChanged: (id) {
            if (id != null) {
              onSelectZikir(zikirList.firstWhere((e) => e.id == id));
            }
          },
        ),
        const SizedBox(height: 10),
        SelectedZikirPreviewCard(
          colors: colors,
          l10n: l10n,
          selection: currentSelection,
          arabicFont: arabicFont,
          isBoldArabic: isBoldArabic,
        ),
        const SizedBox(height: 14),
        _TransferAmountInputSection(
          colors: colors,
          l10n: l10n,
          amountController: amountController,
          quickTransferAmounts: quickTransferAmounts,
          onQuickIncrement: onQuickIncrement,
          onClearAmount: onClearAmount,
          onAmountChanged: onAmountChanged,
        ),
        const SizedBox(height: 14),
        ZikirTipBanner(
          colors: colors,
          text: l10n.addZikirImportTip,
          outlined: true,
        ),
      ],
    );
  }
}

class _TransferAmountInputSection extends StatelessWidget {
  final AppThemeColors colors;
  final AppLocalizations l10n;
  final TextEditingController amountController;
  final List<int> quickTransferAmounts;
  final ValueChanged<int> onQuickIncrement;
  final VoidCallback onClearAmount;
  final VoidCallback onAmountChanged;

  const _TransferAmountInputSection({
    required this.colors,
    required this.l10n,
    required this.amountController,
    required this.quickTransferAmounts,
    required this.onQuickIncrement,
    required this.onClearAmount,
    required this.onAmountChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ZikirFormLabel(text: l10n.addZikirRecitedAmount, colors: colors),
        const SizedBox(height: 6),
        TextField(
          controller: amountController,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          style: TextStyle(
            color: colors.primaryText,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
          decoration: zikirSheetFieldDecoration(
            colors: colors,
            icon: Icons.add_chart_rounded,
            hintText: l10n.addZikirAmountPlaceholder,
            suffixIcon: amountController.text.isNotEmpty
                ? IconButton(
                    icon: Icon(
                      Icons.clear_rounded,
                      size: 18,
                      color: colors.secondaryTextAlt,
                    ),
                    onPressed: onClearAmount,
                  )
                : null,
          ),
          onChanged: (_) => onAmountChanged(),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: quickTransferAmounts.map((amt) {
            return ActionChip(
              label: Text(
                '+$amt',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.bold,
                  color: colors.accent,
                ),
              ),
              backgroundColor: colors.accent.withValues(alpha: 0.10),
              side: BorderSide(color: colors.accent.withValues(alpha: 0.25)),
              padding: const EdgeInsets.symmetric(horizontal: 6),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              onPressed: () {
                HapticService.selectionClick();
                onQuickIncrement(amt);
              },
            );
          }).toList(),
        ),
      ],
    );
  }
}
