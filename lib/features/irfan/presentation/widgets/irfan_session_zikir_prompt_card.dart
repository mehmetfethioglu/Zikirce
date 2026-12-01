import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/services/haptic_service.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../providers/irfan_providers.dart';

class IrfanSessionZikirPromptCard extends ConsumerStatefulWidget {
  final List<String> zikirKeys;

  const IrfanSessionZikirPromptCard({super.key, required this.zikirKeys});

  @override
  ConsumerState<IrfanSessionZikirPromptCard> createState() =>
      _IrfanSessionZikirPromptCardState();
}

class _IrfanSessionZikirPromptCardState
    extends ConsumerState<IrfanSessionZikirPromptCard> {
  String? _selectedZikirKey;
  bool _isActivating = false;

  Future<void> _startSelectedZikir() async {
    final selected = _selectedZikirKey;
    if (selected == null || _isActivating) return;
    HapticService.selectionClick();
    setState(() => _isActivating = true);
    try {
      await ref
          .read(irfanQuizNotifierProvider.notifier)
          .activateLinkedZikir(selected);
      if (mounted) {
        context.go('/zikir');
      }
    } finally {
      if (mounted) {
        setState(() => _isActivating = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isTr = context.l10n.isTurkish;
    final selected = _selectedZikirKey;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.accent.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.fingerprint_rounded, size: 19, color: colors.accent),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isTr
                      ? 'Bu oturumdaki ilgili zikirlerden çekmek ister misiniz?'
                      : 'Would you like to practice a dhikr from this session?',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: colors.primaryText,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            isTr
                ? 'İstediğiniz zikri seçip hemen tesbihata başlayabilirsiniz:'
                : 'Select any related dhikr below to open the counter right away:',
            style: TextStyle(
              fontSize: 12.5,
              height: 1.38,
              color: colors.secondaryTextAlt,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final key in widget.zikirKeys)
                _SelectableZikirChip(
                  label: key,
                  isSelected: selected == key,
                  onTap: () {
                    HapticService.selectionClick();
                    setState(() {
                      _selectedZikirKey = selected == key ? null : key;
                    });
                  },
                ),
            ],
          ),
          if (selected != null) ...[
            const SizedBox(height: 14),
            _StartSelectedZikirButton(
              selectedKey: selected,
              isActivating: _isActivating,
              isTr: isTr,
              onPressed: _startSelectedZikir,
            ),
          ],
        ],
      ),
    );
  }
}

class _StartSelectedZikirButton extends StatelessWidget {
  final String selectedKey;
  final bool isActivating;
  final bool isTr;
  final VoidCallback onPressed;

  const _StartSelectedZikirButton({
    required this.selectedKey,
    required this.isActivating,
    required this.isTr,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: isActivating ? null : onPressed,
        icon: isActivating
            ? const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : const Icon(
                Icons.play_arrow_rounded,
                size: 20,
                color: Colors.white,
              ),
        label: Text(
          isTr
              ? '📿 $selectedKey Çekmeye Başla'
              : '📿 Start Practicing $selectedKey',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: colors.accent,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
    );
  }
}

class _SelectableZikirChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _SelectableZikirChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: isSelected
                ? colors.accent.withValues(alpha: 0.14)
                : colors.pageBackground,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected ? colors.accent : colors.borderStroke,
              width: isSelected ? 1.4 : 1.0,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isSelected) ...[
                Icon(
                  Icons.check_circle_rounded,
                  size: 15,
                  color: colors.accent,
                ),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                  color: isSelected ? colors.accent : colors.primaryText,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
