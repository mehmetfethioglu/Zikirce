import 'package:flutter/material.dart';
import '../../../../../core/services/haptic_service.dart';

/// Compact Bento quick-access card rendered in the 3-up home ribbon.
class QuickAccessIconTile extends StatelessWidget {
  final double? width;
  final double height;
  final String title;
  final String tooltip;
  final Widget iconWidget;
  final Color iconBgColor;
  final String? badgeText;
  final Color? badgeColor;
  final bool isHighlighted;
  final bool compact;
  final Color cardBg;
  final Color borderColor;
  final Color titleColor;
  final Color? shadowColor;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  const QuickAccessIconTile({
    super.key,
    this.width,
    required this.height,
    required this.title,
    required this.tooltip,
    required this.iconWidget,
    required this.iconBgColor,
    this.badgeText,
    this.badgeColor,
    this.isHighlighted = false,
    this.compact = false,
    required this.cardBg,
    required this.borderColor,
    required this.titleColor,
    this.shadowColor,
    required this.onTap,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final iconBoxSize = compact ? 21.0 : 24.0;

    return Tooltip(
      message: tooltip,
      waitDuration: const Duration(milliseconds: 300),
      child: Semantics(
        button: true,
        label: tooltip,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: width,
          height: height,
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(18),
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
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(18),
            child: InkWell(
              onTap: () {
                HapticService.lightImpact();
                onTap();
              },
              onLongPress: onLongPress == null
                  ? null
                  : () {
                      HapticService.selectionClick();
                      onLongPress!();
                    },
              borderRadius: BorderRadius.circular(18),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: compact ? 7 : 9,
                  vertical: compact ? 5 : 6,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: iconBoxSize,
                          height: iconBoxSize,
                          decoration: BoxDecoration(
                            color: iconBgColor,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          alignment: Alignment.center,
                          child: iconWidget,
                        ),
                        if (badgeText != null) ...[
                          const SizedBox(width: 4),
                          Flexible(
                            child: Align(
                              alignment: Alignment.centerRight,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 5,
                                  vertical: 1.5,
                                ),
                                decoration: BoxDecoration(
                                  color:
                                      badgeColor ?? const Color(0xFF10B981),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  badgeText!,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 9.0,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                    height: 1.1,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    Flexible(
                      child: Align(
                        alignment: Alignment.bottomLeft,
                        child: Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: compact ? 10.5 : 11.5,
                            fontWeight: FontWeight.w700,
                            height: 1.1,
                            color: titleColor,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
