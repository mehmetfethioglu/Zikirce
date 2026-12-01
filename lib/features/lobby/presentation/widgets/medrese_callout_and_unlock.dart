import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/tactile_game_button.dart';
import '../../../../data/models/puzzle_level.dart';
import '../../domain/medrese_catalog.dart';
import 'medrese_isometric_painter.dart';

/// Dark-ink speech bubble callout with downward tail matching Reference Image 1.
class IsometricSpeechCallout extends StatelessWidget {
  const IsometricSpeechCallout({
    super.key,
    required this.text,
    required this.onTap,
  });

  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
            decoration: BoxDecoration(
              color: palette.ink,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: palette.warm, width: 1.1),
              boxShadow: [
                BoxShadow(
                  color: palette.ink.withValues(alpha: 0.25),
                  offset: const Offset(0, 3),
                  blurRadius: 7,
                ),
              ],
            ),
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w900,
                color: Colors.white,
              ),
            ),
          ),
          CustomPaint(
            size: const Size(10, 5),
            painter: _BubbleTailPainter(color: palette.ink),
          ),
        ],
      ),
    );
  }
}

class _BubbleTailPainter extends CustomPainter {
  const _BubbleTailPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawPath(
      Path()
        ..moveTo(0, 0)
        ..lineTo(size.width, 0)
        ..lineTo(size.width / 2, size.height)
        ..close(),
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(covariant _BubbleTailPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Shows a sleek modal sheet when tapping a locked historical Medrese.
Future<void> showLockedMedreseSheet({
  required BuildContext context,
  required QuotePack pack,
  required MedreseSpec spec,
  required int playerCoins,
  required int quoteCount,
  required Future<bool> Function() onPurchase,
  required VoidCallback onOpenAtelier,
}) {
  final palette = context.palette;
  final isDark = Theme.of(context).brightness == Brightness.dark;
  final canAfford = playerCoins >= pack.price;

  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (ctx) => Container(
      padding: EdgeInsets.fromLTRB(
        20,
        14,
        20,
        20 + MediaQuery.paddingOf(ctx).bottom,
      ),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        border: Border(top: BorderSide(color: palette.border, width: 1.5)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 38,
            height: 4,
            decoration: BoxDecoration(
              color: palette.border,
              borderRadius: BorderRadius.circular(999),
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: 112,
            height: 108,
            child: CustomPaint(
              painter: MedreseIsometricPainter(
                spec: spec,
                palette: palette,
                unlocked: true,
                selected: true,
                isDark: isDark,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            spec.name,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: palette.ink,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            '${spec.city} • ${spec.yearLabel} • ${spec.eraLabel}',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: palette.accent,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${spec.description} ($quoteCount vecize)',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: palette.inkMuted),
          ),
          const SizedBox(height: 16),
          TactileGameButton(
            expanded: true,
            color: canAfford ? palette.accent : palette.coral,
            icon: canAfford ? Icons.lock_open_rounded : Icons.storefront_rounded,
            label: canAfford
                ? '${pack.price} Akçe ile Medreseyi Aç'
                : 'Atölyede İncele (${pack.price} Akçe)',
            onPressed: () async {
              if (canAfford) {
                final ok = await onPurchase();
                if (ok && ctx.mounted) Navigator.of(ctx).pop();
              } else {
                Navigator.of(ctx).pop();
                onOpenAtelier();
              }
            },
          ),
        ],
      ),
    ),
  );
}
