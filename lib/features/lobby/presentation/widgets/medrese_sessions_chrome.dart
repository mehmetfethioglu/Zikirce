import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/tactile_game_button.dart';
import '../../domain/medrese_catalog.dart';

/// Top diagonal corner banner, star counter pill, and bottom launch dock
/// for [MedreseSessionsScreen].
class MedreseDiagonalHeaderBanner extends StatelessWidget {
  const MedreseDiagonalHeaderBanner({
    super.key,
    required this.spec,
    required this.onBack,
  });

  final MedreseSpec spec;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final bannerColor = Color.lerp(palette.accent, spec.primaryAccent, 0.35)!;
    final topPad = MediaQuery.paddingOf(context).top;
    const triW = 296.0;
    final triH = topPad * 1.45 + 196.0;
    final titleUpper = spec.shortName
        .replaceAll('i', 'İ')
        .replaceAll('ı', 'I')
        .toUpperCase();

    return ClipPath(
      clipper: const _DiagonalCornerClipper(),
      child: SizedBox(
        width: triW,
        height: triH,
        child: ColoredBox(
          color: bannerColor,
          child: Stack(
            children: [
              Positioned(
                top: topPad + 4,
                left: 8,
                child: IconButton(
                  onPressed: onBack,
                  tooltip: 'Medreseden çık',
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                  icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
                ),
              ),
              Positioned(
                left: 14,
                top: topPad + 50,
                width: 168,
                height: 48,
                child: Transform.rotate(
                  angle: -0.56,
                  alignment: Alignment.center,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          titleUpper,
                          maxLines: 1,
                          style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w900,
                            color: palette.warm,
                            letterSpacing: 0.6,
                            height: 1.05,
                          ),
                        ),
                        Text(
                          '${spec.city} • ${spec.yearLabel}',
                          maxLines: 1,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DiagonalCornerClipper extends CustomClipper<Path> {
  const _DiagonalCornerClipper();

  @override
  Path getClip(Size size) => Path()
    ..moveTo(0, 0)
    ..lineTo(size.width, 0)
    ..lineTo(0, size.height)
    ..close();

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

class MedreseStarCounterPill extends StatelessWidget {
  const MedreseStarCounterPill({
    super.key,
    required this.earned,
    required this.maxStars,
  });

  final int earned;
  final int maxStars;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(
        color: palette.surface.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: palette.border, width: 1.4),
        boxShadow: [
          BoxShadow(
            color: palette.ink.withValues(alpha: 0.14),
            offset: const Offset(0, 3),
            blurRadius: 8,
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.star_rounded, size: 20, color: palette.warm),
          const SizedBox(width: 6),
          Text(
            '$earned',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w900,
              color: palette.coral,
            ),
          ),
          Text(
            ' / $maxStars',
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: palette.ink,
            ),
          ),
        ],
      ),
    );
  }
}

class MedreseSessionLaunchDock extends StatelessWidget {
  const MedreseSessionLaunchDock({
    super.key,
    required this.spec,
    required this.currentNode,
    required this.quoteCount,
    required this.onQuoteCountChanged,
    required this.onStart,
  });

  final MedreseSpec spec;
  final MedreseSessionNodeData currentNode;
  final int quoteCount;
  final ValueChanged<int> onQuoteCountChanged;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      decoration: BoxDecoration(
        color: palette.surface.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: palette.inkOutline, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: palette.ink.withValues(alpha: 0.16),
            offset: const Offset(0, 4),
            blurRadius: 12,
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  spec.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w900,
                    color: palette.ink,
                  ),
                ),
              ),
              for (final count in const [3, 4, 5, 6])
                Padding(
                  padding: const EdgeInsets.only(left: 4),
                  child: GestureDetector(
                    onTap: () => onQuoteCountChanged(count),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: quoteCount == count
                            ? palette.accent
                            : palette.surfaceMuted,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '$count',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w900,
                          color: quoteCount == count ? Colors.white : palette.ink,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          TactileGameButton(
            expanded: true,
            compact: true,
            color: palette.accent,
            icon: Icons.play_arrow_rounded,
            label: 'Oturum #${currentNode.sessionNumber} Başlat ($quoteCount Vecize)',
            onPressed: onStart,
          ),
        ],
      ),
    );
  }
}
