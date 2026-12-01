import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../data/models/puzzle_level.dart';
import '../../domain/medrese_catalog.dart';
import 'medrese_isometric_painter.dart';

/// Safely parses a `#RRGGBB` hex accent color from a [QuotePack].
Color parsePackAccentHex(String hex) {
  final cleaned = hex.trim().replaceFirst('#', '');
  if (cleaned.length == 6) {
    final parsed = int.tryParse('FF$cleaned', radix: 16);
    if (parsed != null) return Color(parsed);
  }
  return const Color(0xFF3E8E7E);
}

/// 3D isometric historical Medrese milestone node.
class MedreseBuildingNode extends StatelessWidget {
  const MedreseBuildingNode({
    super.key,
    required this.pack,
    required this.menzilNumber,
    required this.unlocked,
    required this.selected,
    required this.doneCount,
    required this.totalCount,
    required this.onTap,
    this.compact = false,
  });

  final QuotePack pack;
  final int menzilNumber;
  final bool unlocked;
  final bool selected;
  final int doneCount;
  final int totalCount;
  final VoidCallback onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final spec = MedreseCatalog.forPack(pack, index: menzilNumber - 1);
    final ratio =
        totalCount <= 0 ? 0.0 : (doneCount / totalCount).clamp(0.0, 1.0);
    final width = compact ? 114.0 : 138.0;
    final artSize = compact ? 84.0 : 98.0;

    return Semantics(
      label: '${spec.name}, $menzilNumber. menzil',
      button: true,
      selected: selected,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          width: width,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: artSize + 8,
                height: artSize,
                child: CustomPaint(
                  painter: MedreseIsometricPainter(
                    spec: spec,
                    palette: palette,
                    unlocked: unlocked,
                    selected: selected,
                    isDark: isDark,
                  ),
                ),
              ),
              const SizedBox(height: 3),
              unlocked
                  ? _MedreseStarRow(ratio: ratio)
                  : _LockedPricePill(price: pack.price),
              const SizedBox(height: 3),
              Text(
                spec.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: compact ? 11.5 : 12.5,
                  fontWeight: FontWeight.w900,
                  height: 1.15,
                  color: unlocked ? palette.ink : palette.inkMuted,
                ),
              ),
              if (unlocked)
                Text(
                  '${spec.city} • ${spec.yearLabel}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: compact ? 9.5 : 10,
                    fontWeight: FontWeight.w700,
                    color: selected ? palette.warm : palette.accent,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MedreseStarRow extends StatelessWidget {
  const _MedreseStarRow({required this.ratio});
  final double ratio;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    const thresholds = [0.25, 0.60, 1.0];
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final t in thresholds)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 1),
            child: Icon(
              ratio >= t ? Icons.star_rounded : Icons.star_outline_rounded,
              size: 14,
              color: ratio >= t
                  ? palette.warm
                  : palette.inkMuted.withValues(alpha: 0.35),
            ),
          ),
      ],
    );
  }
}

class _LockedPricePill extends StatelessWidget {
  const _LockedPricePill({required this.price});
  final int price;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: palette.coral.withValues(alpha: 0.85)),
      ),
      child: Text(
        '$price Akçe',
        style: TextStyle(
          fontSize: 9.5,
          fontWeight: FontWeight.w800,
          color: palette.coral,
        ),
      ),
    );
  }
}
