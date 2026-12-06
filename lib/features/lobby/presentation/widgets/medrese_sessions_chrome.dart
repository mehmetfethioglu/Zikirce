import 'package:flutter/material.dart';

import '../../../../core/widgets/tactile_game_button.dart';
import '../../domain/medrese_catalog.dart';
import '../../world_25d/town_twilight_palette.dart';

/// Top diagonal corner banner, star counter pill, and bottom launch dock
/// for [MedreseSessionsScreen], harmonized with Yol A petroleum-glass & gold.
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
    final bannerColor = Color.lerp(TownTwilightPalette.courtyardMid, spec.primaryAccent, 0.34)!;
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
                  icon: const Icon(Icons.arrow_back_rounded, color: TownTwilightPalette.hudText),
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
                          style: const TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w900,
                            color: TownTwilightPalette.goldSoft,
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
                            color: TownTwilightPalette.hudText,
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
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(
        color: TownTwilightPalette.hudSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: TownTwilightPalette.gold.withValues(alpha: 0.55),
          width: 1.4,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x55081418),
            offset: Offset(0, 3),
            blurRadius: 10,
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.star_rounded, size: 20, color: TownTwilightPalette.gold),
          const SizedBox(width: 6),
          Text(
            '$earned',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w900,
              color: TownTwilightPalette.goldSoft,
            ),
          ),
          Text(
            ' / $maxStars',
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: TownTwilightPalette.hudTextMuted,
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
    this.runnerBonusSeconds = 0,
    required this.onQuoteCountChanged,
    required this.onStart,
  });

  final MedreseSpec spec;
  final MedreseSessionNodeData currentNode;
  final int quoteCount;
  final int runnerBonusSeconds;
  final ValueChanged<int> onQuoteCountChanged;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      decoration: BoxDecoration(
        color: TownTwilightPalette.hudBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: TownTwilightPalette.gold.withValues(alpha: 0.55),
          width: 1.4,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x66081418),
            offset: Offset(0, 5),
            blurRadius: 14,
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (runnerBonusSeconds > 0) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: TownTwilightPalette.gold.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: TownTwilightPalette.gold.withValues(alpha: 0.5)),
              ),
              child: Text(
                '+$runnerBonusSeconds sn Koşu Oturum Bonusu Hazır',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: TownTwilightPalette.goldSoft,
                ),
              ),
            ),
            const SizedBox(height: 6),
          ],
          Row(
            children: [
              Expanded(
                child: Text(
                  spec.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w900,
                    color: TownTwilightPalette.hudText,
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
                            ? TownTwilightPalette.emerald
                            : TownTwilightPalette.courtyardTop,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: quoteCount == count
                              ? TownTwilightPalette.emeraldGlow
                              : TownTwilightPalette.hudBorder,
                          width: 1.0,
                        ),
                      ),
                      child: Text(
                        '$count',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w900,
                          color: quoteCount == count
                              ? Colors.white
                              : TownTwilightPalette.hudTextMuted,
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
            color: TownTwilightPalette.emerald,
            icon: Icons.play_arrow_rounded,
            label: 'Oturum #${currentNode.sessionNumber} Başlat ($quoteCount Vecize)',
            onPressed: onStart,
          ),
        ],
      ),
    );
  }
}
