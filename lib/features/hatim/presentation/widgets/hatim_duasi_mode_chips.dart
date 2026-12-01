import 'package:flutter/material.dart';
import '../../../../core/services/haptic_service.dart';

enum HatimDuasiDisplayMode {
  arabicOnly, // Matbû Mushaf Arapça (Varsayılan)
  all, // Arapça + Okunuş + Meâl
  readingAndMeaning, // Okunuş + Meâl
  meaningOnly, // Sadece Meâl
}

class HatimDuasiModeChipsBar extends StatelessWidget {
  final HatimDuasiDisplayMode displayMode;
  final Color cardBg;
  final Color borderStroke;
  final Color primaryTextColor;
  final ValueChanged<HatimDuasiDisplayMode> onSelectMode;

  const HatimDuasiModeChipsBar({
    super.key,
    required this.displayMode,
    required this.cardBg,
    required this.borderStroke,
    required this.primaryTextColor,
    required this.onSelectMode,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
      child: Row(
        children: [
          _HatimDuasiModeChip(
            label: 'Matbû Arapça',
            icon: '🕋',
            isSelected: displayMode == HatimDuasiDisplayMode.arabicOnly,
            cardBg: cardBg,
            borderStroke: borderStroke,
            primaryTextColor: primaryTextColor,
            onTap: () => onSelectMode(HatimDuasiDisplayMode.arabicOnly),
          ),
          const SizedBox(width: 8),
          _HatimDuasiModeChip(
            label: 'Tümü (Arapça + Okunuş + Meâl)',
            icon: '📖',
            isSelected: displayMode == HatimDuasiDisplayMode.all,
            cardBg: cardBg,
            borderStroke: borderStroke,
            primaryTextColor: primaryTextColor,
            onTap: () => onSelectMode(HatimDuasiDisplayMode.all),
          ),
          const SizedBox(width: 8),
          _HatimDuasiModeChip(
            label: 'Okunuş & Meâl',
            icon: '🌿',
            isSelected: displayMode == HatimDuasiDisplayMode.readingAndMeaning,
            cardBg: cardBg,
            borderStroke: borderStroke,
            primaryTextColor: primaryTextColor,
            onTap: () => onSelectMode(HatimDuasiDisplayMode.readingAndMeaning),
          ),
          const SizedBox(width: 8),
          _HatimDuasiModeChip(
            label: 'Sadece Meâl',
            icon: '✨',
            isSelected: displayMode == HatimDuasiDisplayMode.meaningOnly,
            cardBg: cardBg,
            borderStroke: borderStroke,
            primaryTextColor: primaryTextColor,
            onTap: () => onSelectMode(HatimDuasiDisplayMode.meaningOnly),
          ),
        ],
      ),
    );
  }
}

class _HatimDuasiModeChip extends StatelessWidget {
  final String label;
  final String icon;
  final bool isSelected;
  final Color cardBg;
  final Color borderStroke;
  final Color primaryTextColor;
  final VoidCallback onTap;

  const _HatimDuasiModeChip({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.cardBg,
    required this.borderStroke,
    required this.primaryTextColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          HapticService.selectionClick();
          onTap();
        },
        borderRadius: BorderRadius.circular(12),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: isSelected ? const Color(0xFF165241) : cardBg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected ? const Color(0xFFD4AF37) : borderStroke,
              width: isSelected ? 1.3 : 1.0,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(icon, style: const TextStyle(fontSize: 13)),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.bold,
                  color: isSelected ? Colors.white : primaryTextColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
