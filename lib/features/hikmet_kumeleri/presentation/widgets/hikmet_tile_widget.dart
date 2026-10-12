import 'dart:math';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lugat/core/constants/app_colors.dart';

class HikmetTileWidget extends StatefulWidget {
  final String word;
  final bool isSelected;
  final bool isShaking;
  final VoidCallback onTap;

  const HikmetTileWidget({
    super.key,
    required this.word,
    required this.isSelected,
    required this.isShaking,
    required this.onTap,
  });

  @override
  State<HikmetTileWidget> createState() => _HikmetTileWidgetState();
}

class _HikmetTileWidgetState extends State<HikmetTileWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _shakeController;

  @override
  void initState() {
    super.initState();
    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
  }

  @override
  void didUpdateWidget(covariant HikmetTileWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isShaking && !oldWidget.isShaking) {
      _shakeController.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _shakeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AnimatedBuilder(
      animation: _shakeController,
      builder: (context, child) {
        // Shake offset (sinusoidal dampening)
        final sineValue = sin(_shakeController.value * pi * 8);
        final dx = sineValue * (1.0 - _shakeController.value) * 8.0;

        return Transform.translate(
          offset: Offset(dx, 0),
          child: child,
        );
      },
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          decoration: BoxDecoration(
            color: widget.isShaking
                ? AppColors.crimsonInk.withValues(alpha: 0.2)
                : (widget.isSelected
                    ? (isDark
                        ? AppColors.varakGold.withValues(alpha: 0.25)
                        : const Color(0xFFFDE68A))
                    : (isDark
                        ? AppColors.darkParchmentCard
                        : AppColors.parchmentCard)),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: widget.isShaking
                  ? AppColors.crimsonInk
                  : (widget.isSelected
                      ? AppColors.varakGold
                      : (isDark
                          ? AppColors.darkParchmentBorder
                          : AppColors.parchmentBorder)),
              width: widget.isSelected ? 2.0 : 1.2,
            ),
            boxShadow: widget.isSelected
                ? [
                    BoxShadow(
                      color: AppColors.varakGold.withValues(alpha: 0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ]
                : [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.06),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
          ),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                widget.word,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.cinzel(
                  fontSize: widget.word.length > 8 ? 12 : 14,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.1,
                  color: widget.isShaking
                      ? AppColors.crimsonInk
                      : (widget.isSelected
                          ? (isDark ? AppColors.varakGoldLight : const Color(0xFF78350F))
                          : (isDark
                              ? AppColors.darkInkPrimary
                              : AppColors.inkPrimary)),
                ),
              ),
              if (widget.isSelected) ...[
                const SizedBox(height: 2),
                Container(
                  width: 14,
                  height: 2,
                  decoration: BoxDecoration(
                    color: AppColors.varakGold,
                    borderRadius: BorderRadius.circular(1),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
