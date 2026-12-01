import 'package:flutter/material.dart';

import '../../../../core/services/haptic_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/mukabele_tv_sync_helper.dart';

/// Zikirce TV modu için Ok-Ses gecikme dengeleme (sync offset) alt çekmecesi.
void showMukabeleTvAudioSyncSheet({
  required BuildContext context,
  required int Function() getEffectiveOffsetMs,
  required int? Function() getSavedOffsetMs,
  required Future<void> Function(int? next) onSaveOffset,
}) {
  HapticService.selectionClick();
  showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _MukabeleTvAudioSyncSheetContent(
      getEffectiveOffsetMs: getEffectiveOffsetMs,
      getSavedOffsetMs: getSavedOffsetMs,
      onSaveOffset: onSaveOffset,
    ),
  );
}

class _MukabeleTvAudioSyncSheetContent extends StatefulWidget {
  final int Function() getEffectiveOffsetMs;
  final int? Function() getSavedOffsetMs;
  final Future<void> Function(int? next) onSaveOffset;

  const _MukabeleTvAudioSyncSheetContent({
    required this.getEffectiveOffsetMs,
    required this.getSavedOffsetMs,
    required this.onSaveOffset,
  });

  @override
  State<_MukabeleTvAudioSyncSheetContent> createState() =>
      _MukabeleTvAudioSyncSheetContentState();
}

class _MukabeleTvAudioSyncSheetContentState
    extends State<_MukabeleTvAudioSyncSheetContent> {
  Future<void> _applyOffset(int? next) async {
    HapticService.selectionClick();
    await widget.onSaveOffset(next);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? const Color(0xFF1B1E24) : Colors.white;
    final textColor = isDark ? Colors.white : const Color(0xFF1E2B27);
    final subColor = isDark ? Colors.white60 : Colors.black54;
    final gold = isDark ? AppColors.gold400 : const Color(0xFFB57D15);
    final currentMs = widget.getEffectiveOffsetMs();
    final isAuto = widget.getSavedOffsetMs() == null;

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 42,
            height: 4,
            decoration: BoxDecoration(
              color: isDark ? Colors.white24 : Colors.black12,
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          const SizedBox(height: 14),
          _TvSyncSheetHeader(
            currentMs: currentMs,
            isAuto: isAuto,
            gold: gold,
            textColor: textColor,
          ),
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Ok önden gidiyorsa sola (-), ses önden gidiyorsa sağa (+) kaydırın.',
              style: TextStyle(fontSize: 12, color: subColor),
            ),
          ),
          const SizedBox(height: 12),
          _TvSyncSliderRow(
            currentMs: currentMs,
            gold: gold,
            onApplyOffset: _applyOffset,
          ),
          const SizedBox(height: 8),
          _TvSyncPresetWrap(
            currentMs: currentMs,
            isAuto: isAuto,
            isDark: isDark,
            gold: gold,
            textColor: textColor,
            onApplyOffset: _applyOffset,
          ),
        ],
      ),
    );
  }
}

class _TvSyncSheetHeader extends StatelessWidget {
  final int currentMs;
  final bool isAuto;
  final Color gold;
  final Color textColor;

  const _TvSyncSheetHeader({
    required this.currentMs,
    required this.isAuto,
    required this.gold,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(Icons.av_timer_rounded, color: gold, size: 22),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            'TV Ok–Ses Senkron Ayarı',
            style: TextStyle(
              fontSize: 16.5,
              fontWeight: FontWeight.bold,
              color: textColor,
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: gold.withValues(alpha: 0.18),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            '${currentMs > 0 ? '+' : ''}$currentMs ms${isAuto ? ' (Oto)' : ''}',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              color: gold,
            ),
          ),
        ),
      ],
    );
  }
}

class _TvSyncSliderRow extends StatelessWidget {
  final int currentMs;
  final Color gold;
  final Future<void> Function(int? next) onApplyOffset;

  const _TvSyncSliderRow({
    required this.currentMs,
    required this.gold,
    required this.onApplyOffset,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconButton(
          onPressed: () => onApplyOffset(currentMs - MukabeleTvSyncHelper.stepMs),
          icon: Icon(Icons.remove_circle_outline, color: gold),
        ),
        Expanded(
          child: Slider(
            value: currentMs.toDouble(),
            min: MukabeleTvSyncHelper.minOffsetMs.toDouble(),
            max: MukabeleTvSyncHelper.maxOffsetMs.toDouble(),
            divisions: (MukabeleTvSyncHelper.maxOffsetMs -
                    MukabeleTvSyncHelper.minOffsetMs) ~/
                MukabeleTvSyncHelper.stepMs,
            activeColor: gold,
            onChanged: (val) => onApplyOffset(val.round()),
          ),
        ),
        IconButton(
          onPressed: () => onApplyOffset(currentMs + MukabeleTvSyncHelper.stepMs),
          icon: Icon(Icons.add_circle_outline, color: gold),
        ),
      ],
    );
  }
}

class _TvSyncPresetWrap extends StatelessWidget {
  final int currentMs;
  final bool isAuto;
  final bool isDark;
  final Color gold;
  final Color textColor;
  final Future<void> Function(int? next) onApplyOffset;

  const _TvSyncPresetWrap({
    required this.currentMs,
    required this.isAuto,
    required this.isDark,
    required this.gold,
    required this.textColor,
    required this.onApplyOffset,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      alignment: WrapAlignment.center,
      children: [
        _TvSyncPresetChip(
          label: 'Otomatik',
          selected: isAuto,
          isDark: isDark,
          gold: gold,
          textColor: textColor,
          onSelected: () => onApplyOffset(null),
        ),
        _TvSyncPresetChip(
          label: 'Telefon (0ms)',
          selected: !isAuto && currentMs == 0,
          isDark: isDark,
          gold: gold,
          textColor: textColor,
          onSelected: () => onApplyOffset(0),
        ),
        _TvSyncPresetChip(
          label: 'TV / HDMI (-180ms)',
          selected: !isAuto &&
              currentMs == MukabeleTvSyncHelper.defaultTvOrWiredOffsetMs,
          isDark: isDark,
          gold: gold,
          textColor: textColor,
          onSelected: () =>
              onApplyOffset(MukabeleTvSyncHelper.defaultTvOrWiredOffsetMs),
        ),
        _TvSyncPresetChip(
          label: 'Kablosuz (-280ms)',
          selected: !isAuto &&
              currentMs == MukabeleTvSyncHelper.defaultWirelessCastOffsetMs,
          isDark: isDark,
          gold: gold,
          textColor: textColor,
          onSelected: () =>
              onApplyOffset(MukabeleTvSyncHelper.defaultWirelessCastOffsetMs),
        ),
      ],
    );
  }
}

class _TvSyncPresetChip extends StatelessWidget {
  final String label;
  final bool selected;
  final bool isDark;
  final Color gold;
  final Color textColor;
  final VoidCallback onSelected;

  const _TvSyncPresetChip({
    required this.label,
    required this.selected,
    required this.isDark,
    required this.gold,
    required this.textColor,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: selected ? Colors.black : textColor,
        ),
      ),
      selected: selected,
      selectedColor: gold,
      backgroundColor:
          isDark ? const Color(0xFF262A34) : const Color(0xFFF3EFE6),
      onSelected: (_) => onSelected(),
    );
  }
}
