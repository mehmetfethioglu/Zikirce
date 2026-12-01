import 'package:flutter/material.dart';
import '../../../../../core/services/haptic_service.dart';

/// Ana sayfa hızlı erişim şeridi tekil ikon kutusu.
class QuickAccessIconTile extends StatelessWidget {
  final double size;
  final String tooltip;
  final Widget iconWidget;
  final String? badgeText;
  final Color? badgeColor;
  final bool isHighlighted;
  final Color cardBg;
  final Color borderColor;
  final Color? shadowColor;
  final VoidCallback onTap;

  const QuickAccessIconTile({
    super.key,
    required this.size,
    required this.tooltip,
    required this.iconWidget,
    this.badgeText,
    this.badgeColor,
    this.isHighlighted = false,
    required this.cardBg,
    required this.borderColor,
    this.shadowColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      waitDuration: const Duration(milliseconds: 300),
      child: Semantics(
        button: true,
        label: tooltip,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(16),
              child: InkWell(
                onTap: () {
                  HapticService.lightImpact();
                  onTap();
                },
                borderRadius: BorderRadius.circular(16),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: size,
                  height: size,
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: borderColor,
                      width: isHighlighted ? 1.5 : 1.0,
                    ),
                    boxShadow: shadowColor != null
                        ? [
                            BoxShadow(
                              color: shadowColor!,
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ]
                        : null,
                  ),
                  child: Center(child: iconWidget),
                ),
              ),
            ),
            if (badgeText != null)
              Positioned(
                top: -3,
                right: -3,
                child: IgnorePointer(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 1.5,
                    ),
                    constraints: const BoxConstraints(
                      minWidth: 18,
                      minHeight: 16,
                    ),
                    decoration: BoxDecoration(
                      color: badgeColor ?? const Color(0xFF10B981),
                      borderRadius: BorderRadius.circular(10),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.22),
                          blurRadius: 4,
                          offset: const Offset(0, 1),
                        ),
                      ],
                    ),
                    child: Center(
                      child: Text(
                        badgeText!,
                        style: const TextStyle(
                          fontSize: 9.0,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                          height: 1.1,
                        ),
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
