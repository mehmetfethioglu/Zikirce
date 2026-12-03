import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/services/haptic_service.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../../../core/widgets/quran_style_arabic_text.dart';
import '../../domain/models/religious_calendar_models.dart';
import '../../services/ramadan_imsakiye_service.dart';

/// Ramazan son 10 gün / Kadir Gecesi odağı ve Fitre & Fidye hesaplayıcı kartları.
class RamadanLastTenNightsCard extends StatelessWidget {
  final RamadanStatus status;
  final bool isTr;
  final AppThemeColors colors;

  const RamadanLastTenNightsCard({
    super.key,
    required this.status,
    required this.isTr,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    const gold = Color(0xFFD4A574);
    const oddNights = [21, 23, 25, 27, 29];
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: gold.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: gold.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text('🌟', style: TextStyle(fontSize: 16)),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  isTr
                      ? 'Son 10 Gün & Kadir Gecesi Odağı'
                      : 'Last 10 Nights & Laylat al-Qadr',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: colors.primaryText,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final night in oddNights)
                _OddNightChip(
                  night: night,
                  isActiveNight: status.isActive && status.currentDay == night,
                  isTr: isTr,
                  colors: colors,
                ),
            ],
          ),
          const SizedBox(height: 8),
          QuranStyleArabicText(
            text: 'اللَّهُمَّ إِنَّكَ عَفُوٌّ تُحِبُّ الْعَفْوَ فَاعْفُ عَنِّي',
            fontSize: 21,
            height: 2.0,
            color: colors.primaryText,
            textAlign: TextAlign.right,
          ),
          const SizedBox(height: 4),
          Text(
            isTr
                ? '“Allah’ım! Sen affedicisin, affetmeyi seversin; beni de affet.”'
                : '“O Allah, You are Pardoning and love to pardon, so pardon me.”',
            style: TextStyle(fontSize: 11.5, color: colors.secondaryTextAlt),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () {
                HapticService.selectionClick();
                GoRouter.maybeOf(context)?.go('/zikir');
              },
              icon: const Icon(Icons.fingerprint_rounded, size: 16),
              label: Text(isTr ? 'Zikirde Başlat' : 'Open in Dhikr'),
              style: TextButton.styleFrom(foregroundColor: colors.accent),
            ),
          ),
        ],
      ),
    );
  }
}

class _OddNightChip extends StatelessWidget {
  final int night;
  final bool isActiveNight;
  final bool isTr;
  final AppThemeColors colors;

  const _OddNightChip({
    required this.night,
    required this.isActiveNight,
    required this.isTr,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    const gold = Color(0xFFD4A574);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: isActiveNight ? gold : colors.cardBackground,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: gold.withValues(alpha: 0.5)),
      ),
      child: Text(
        night == 27 ? '$night. ⭐' : (isTr ? '$night. Gece' : 'Night $night'),
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          color: isActiveNight ? Colors.white : colors.primaryText,
        ),
      ),
    );
  }
}

class FitreCalculatorCard extends StatelessWidget {
  final int personCount;
  final double dailyAmount;
  final bool isTr;
  final AppThemeColors colors;
  final ValueChanged<int> onChangedPersons;
  final ValueChanged<double> onChangedAmount;

  const FitreCalculatorCard({
    super.key,
    required this.personCount,
    required this.dailyAmount,
    required this.isTr,
    required this.colors,
    required this.onChangedPersons,
    required this.onChangedAmount,
  });

  Future<void> _showCustomAmountDialog(
    BuildContext context,
    String currency,
  ) async {
    final result = await showDialog<double>(
      context: context,
      builder: (_) => _CustomFitreAmountDialog(
        initialAmount: dailyAmount,
        currency: currency,
        isTr: isTr,
        colors: colors,
      ),
    );
    if (result != null) {
      onChangedAmount(result);
    }
  }

  @override
  Widget build(BuildContext context) {
    final total = RamadanImsakiyeService.calculateFitreTotal(
      personCount: personCount,
      dailyAmount: dailyAmount,
    );
    const presets = [240.0, 300.0, 400.0];
    final currency = isTr ? '₺' : '\$';
    final isCustom = !presets.any((p) => p.toInt() == dailyAmount.round());

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.pageBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.borderStroke),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                isTr ? 'Fitre & Fidye Hesaplayıcı' : 'Zakat al-Fitr Calculator',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: colors.primaryText,
                ),
              ),
              Text(
                '${total.toStringAsFixed(0)} $currency',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: colors.accent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 4,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                isTr ? 'Kişi:' : 'People:',
                style: TextStyle(fontSize: 12, color: colors.secondaryTextAlt),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: personCount > 1
                    ? () {
                        HapticService.selectionClick();
                        onChangedPersons(personCount - 1);
                      }
                    : null,
                icon: const Icon(Icons.remove_circle_outline, size: 19),
              ),
              Text(
                '$personCount',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: colors.primaryText,
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: () {
                  HapticService.selectionClick();
                  onChangedPersons(personCount + 1);
                },
                icon: const Icon(Icons.add_circle_outline, size: 19),
              ),
              for (final p in presets)
                ChoiceChip(
                  label: Text('${p.toInt()}$currency'),
                  selected: dailyAmount.round() == p.toInt(),
                  visualDensity: VisualDensity.compact,
                  labelStyle: TextStyle(
                    fontSize: 11,
                    color: dailyAmount.round() == p.toInt()
                        ? Colors.white
                        : colors.primaryText,
                  ),
                  selectedColor: colors.accent,
                  onSelected: (_) {
                    HapticService.selectionClick();
                    onChangedAmount(p);
                  },
                ),
              ActionChip(
                label: Text(
                  isCustom
                      ? (isTr
                          ? 'Özel (${dailyAmount.toInt()}$currency)'
                          : 'Custom (${dailyAmount.toInt()}$currency)')
                      : (isTr ? 'Özel' : 'Custom'),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: isCustom ? colors.accent : colors.primaryText,
                  ),
                ),
                visualDensity: VisualDensity.compact,
                side: BorderSide(
                  color: isCustom ? colors.accent : colors.borderStroke,
                ),
                onPressed: () {
                  HapticService.selectionClick();
                  _showCustomAmountDialog(context, currency);
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CustomFitreAmountDialog extends StatefulWidget {
  final double initialAmount;
  final String currency;
  final bool isTr;
  final AppThemeColors colors;

  const _CustomFitreAmountDialog({
    required this.initialAmount,
    required this.currency,
    required this.isTr,
    required this.colors,
  });

  @override
  State<_CustomFitreAmountDialog> createState() =>
      _CustomFitreAmountDialogState();
}

class _CustomFitreAmountDialogState extends State<_CustomFitreAmountDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialAmount.toStringAsFixed(0),
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.colors;
    return AlertDialog(
      backgroundColor: c.cardBackground,
      title: Text(
        widget.isTr ? 'Günlük Fitre Tutarı (${widget.currency})' : 'Daily Fitre Amount (${widget.currency})',
        style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: c.primaryText),
      ),
      content: TextField(
        controller: _controller,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        autofocus: true,
        style: TextStyle(color: c.primaryText),
        decoration: InputDecoration(
          hintText: widget.isTr ? 'Örn: 350' : 'e.g. 20',
          suffixText: widget.currency,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(widget.isTr ? 'İptal' : 'Cancel'),
        ),
        FilledButton(
          onPressed: () {
            final parsed = double.tryParse(_controller.text.trim().replaceAll(',', '.'));
            if (parsed != null && parsed >= 1.0) {
              Navigator.of(context).pop(parsed.clamp(1.0, 100000.0));
            }
          },
          child: Text(widget.isTr ? 'Uygula' : 'Apply'),
        ),
      ],
    );
  }
}
