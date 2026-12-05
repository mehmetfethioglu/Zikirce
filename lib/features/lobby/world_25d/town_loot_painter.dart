import 'package:flutter/material.dart';

import 'town_camera_helper.dart';
import 'town_loot_models.dart';
import 'town_map_data.dart';
import 'town_twilight_palette.dart';

/// Paints the extended deep petroleum-twilight valley behind `town_map.webp`.
void paintTwilightValleyBase(Canvas canvas, Rect fullRect) {
  final bgShader = const LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      TownTwilightPalette.groundTop,
      TownTwilightPalette.groundMid,
      TownTwilightPalette.groundMid,
      TownTwilightPalette.groundLow,
    ],
  ).createShader(fullRect);
  canvas.drawRect(fullRect, Paint()..shader = bgShader);
}

/// Blends the edges of `town_map.webp` seamlessly into [TownTwilightPalette.edgeBlend].
void paintTwilightEdgeBlend(Canvas canvas, Rect rect, Rect fullRect) {
  const blend = TownTwilightPalette.edgeBlend;
  const transparent = Color(0x002A3E3F);

  if (rect.top > 2.0) {
    final r = Rect.fromLTWH(rect.left, rect.top, rect.width, 28);
    canvas.drawRect(
      r,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [blend, transparent],
        ).createShader(r),
    );
  }
  if (rect.bottom < fullRect.bottom - 2.0) {
    final r = Rect.fromLTWH(rect.left, rect.bottom - 28, rect.width, 28);
    canvas.drawRect(
      r,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [blend, transparent],
        ).createShader(r),
    );
  }
  if (rect.left > 2.0) {
    final r = Rect.fromLTWH(rect.left, rect.top, 28, rect.height);
    canvas.drawRect(
      r,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [blend, transparent],
        ).createShader(r),
    );
  }
  if (rect.right < fullRect.right - 2.0) {
    final r = Rect.fromLTWH(rect.right - 28, rect.top, 28, rect.height);
    canvas.drawRect(
      r,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.centerRight,
          end: Alignment.centerLeft,
          colors: [blend, transparent],
        ).createShader(r),
    );
  }
}

/// Paints candlelit golden/emerald architectural markers for Yol A landmarks.
void paintTwilightLanternLandmarks({
  required Canvas canvas,
  required Rect townRect,
  required List<TownBuildingAnchor> landmarks,
  required Set<String> unlockedAnchorIds,
  required Set<String> progressedAnchorIds,
  required Set<String> completedAnchorIds,
  required String? selectedAnchorId,
  required String? activePackAnchorId,
  required bool daily27Completed,
}) {
  for (final anchor in landmarks) {
    final center = normToStage(anchor.baseOffset, townRect);
    final isSelected = anchor.id == selectedAnchorId;
    final isActivePack = anchor.id == activePackAnchorId;

    if (isSelected || isActivePack) {
      final rx = (anchor.hitRadius * townRect.width * (isSelected ? 0.96 : 0.78)).clamp(13.0, 52.0);
      final ry = (anchor.hitRadius * townRect.width * (isSelected ? 0.68 : 0.54)).clamp(10.0, 42.0);
      final ringRect = Rect.fromCenter(center: center, width: rx * 2, height: ry * 2);
      canvas.drawOval(
        ringRect,
        Paint()..color = TownTwilightPalette.goldSoft.withValues(alpha: isSelected ? 0.22 : 0.10),
      );
      canvas.drawOval(
        ringRect,
        Paint()
          ..color = TownTwilightPalette.gold.withValues(alpha: isSelected ? 0.92 : 0.55)
          ..style = PaintingStyle.stroke
          ..strokeWidth = isSelected ? 2.4 : 1.5,
      );
    }

    if (anchor.kind == TownLandmarkKind.daily27) {
      final auraColor = daily27Completed
          ? TownTwilightPalette.emeraldGlow
          : const Color(0xFF29B6D8);
      _paintRadialAura(canvas, center, 26.0, auraColor, alpha: 0.34);
      canvas.drawOval(
        Rect.fromCenter(center: center, width: 30, height: 19),
        Paint()
          ..color = auraColor.withValues(alpha: 0.78)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0,
      );
      canvas.drawCircle(
        Offset(center.dx, center.dy - 12),
        4.2,
        Paint()
          ..color = daily27Completed
              ? TownTwilightPalette.emeraldGlow
              : TownTwilightPalette.gold,
      );
    } else if (anchor.kind == TownLandmarkKind.monument) {
      _paintRadialAura(canvas, center, 24.0, TownTwilightPalette.gold, alpha: 0.26);
    } else {
      final completed = completedAnchorIds.contains(anchor.id);
      final progressed = progressedAnchorIds.contains(anchor.id);
      final unlocked = unlockedAnchorIds.contains(anchor.id);
      final beadCenter = Offset(center.dx, center.dy - 6.0);

      if (completed) {
        _paintRadialAura(canvas, beadCenter, 18.0, TownTwilightPalette.gold, alpha: 0.45);
        canvas.drawCircle(beadCenter, 4.4, Paint()..color = TownTwilightPalette.goldSoft);
        canvas.drawCircle(beadCenter, 2.5, Paint()..color = TownTwilightPalette.emeraldGlow);
      } else if (progressed) {
        _paintRadialAura(canvas, beadCenter, 14.0, TownTwilightPalette.gold, alpha: 0.35);
        canvas.drawCircle(beadCenter, 3.6, Paint()..color = TownTwilightPalette.gold);
      } else if (unlocked) {
        _paintRadialAura(canvas, beadCenter, 10.0, TownTwilightPalette.goldSoft, alpha: 0.25);
        canvas.drawCircle(beadCenter, 2.8, Paint()..color = TownTwilightPalette.goldSoft);
      } else {
        canvas.drawCircle(beadCenter, 3.0, Paint()..color = const Color(0x88162E35));
        canvas.drawCircle(
          beadCenter,
          3.0,
          Paint()
            ..color = TownTwilightPalette.hudBorder
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.0,
        );
      }
    }
  }
}

/// Paints a soft warm amber lantern pool beneath Halil on the twilight road.
void paintHalilLanternGlow(Canvas canvas, Offset foot, double drawH, double opacity) {
  if (opacity <= 0.01) return;
  final center = Offset(foot.dx, foot.dy - drawH * 0.22);
  _paintRadialAura(
    canvas,
    center,
    (drawH * 0.65).clamp(24.0, 62.0),
    TownTwilightPalette.gold,
    alpha: 0.28 * opacity,
  );
}

/// Paints collectible golden Akçe coins and emerald İrfan crystals along the road.
void paintTownLootDrops({
  required Canvas canvas,
  required Rect townRect,
  required List<TownLootDrop> drops,
  double spawnScale = 1.0,
}) {
  if (drops.isEmpty) return;
  final scale = spawnScale.clamp(0.25, 1.0);
  final baseR = (townRect.width * 0.0185).clamp(6.0, 9.5) * scale;

  for (final drop in drops) {
    final c = normToStage(drop.offset, townRect);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(c.dx, c.dy + baseR * 0.72),
        width: baseR * 1.9,
        height: baseR * 0.72,
      ),
      Paint()..color = const Color(0x660B181C),
    );

    if (drop.kind == TownLootKind.coin) {
      _paintRadialAura(canvas, c, baseR * 2.3, TownTwilightPalette.gold, alpha: 0.42);
      final coinRect = Rect.fromCircle(center: c, radius: baseR);
      canvas.drawCircle(
        c,
        baseR,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFFFF1B8), TownTwilightPalette.gold, Color(0xFF9A5D12)],
          ).createShader(coinRect),
      );
      canvas.drawCircle(
        c,
        baseR,
        Paint()
          ..color = TownTwilightPalette.goldSoft
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2,
      );
      canvas.drawCircle(
        Offset(c.dx - baseR * 0.26, c.dy - baseR * 0.26),
        baseR * 0.24,
        Paint()..color = Colors.white.withValues(alpha: 0.85),
      );
    } else {
      _paintRadialAura(canvas, c, baseR * 2.4, TownTwilightPalette.emeraldGlow, alpha: 0.44);
      final r = baseR * 1.12;
      final diamond = Path()
        ..moveTo(c.dx, c.dy - r)
        ..lineTo(c.dx + r * 0.82, c.dy)
        ..lineTo(c.dx, c.dy + r)
        ..lineTo(c.dx - r * 0.82, c.dy)
        ..close();
      canvas.drawPath(
        diamond,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF9DF4E2), TownTwilightPalette.emerald, Color(0xFF194D46)],
          ).createShader(Rect.fromCircle(center: c, radius: r)),
      );
      canvas.drawPath(
        diamond,
        Paint()
          ..color = const Color(0xFFD7FFF6)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.1,
      );
      canvas.drawCircle(
        Offset(c.dx, c.dy - r * 0.25),
        baseR * 0.20,
        Paint()..color = Colors.white.withValues(alpha: 0.90),
      );
    }
  }
}

/// Paints rising `+X` labels for recently harvested loot drops.
void paintFloatingLootPops({
  required Canvas canvas,
  required Rect townRect,
  required List<TownLootPop> pops,
  required double popProgress,
}) {
  if (pops.isEmpty || popProgress >= 1.0) return;
  final eased = Curves.easeOutCubic.transform(popProgress.clamp(0.0, 1.0));
  final alpha = (1.0 - eased).clamp(0.0, 1.0);

  for (final pop in pops) {
    final anchor = normToStage(pop.offset, townRect);
    final textColor = (pop.kind == TownLootKind.coin
            ? TownTwilightPalette.goldSoft
            : const Color(0xFF9DF4E2))
        .withValues(alpha: alpha);
    final label = pop.kind == TownLootKind.coin
        ? '+${pop.amount} Akçe'
        : '+${pop.amount} İrfan';

    final tp = TextPainter(
      text: TextSpan(
        text: label,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w900,
          color: textColor,
          shadows: [
            Shadow(
              color: const Color(0xCC0D1C21).withValues(alpha: alpha),
              offset: const Offset(0, 1.5),
              blurRadius: 4,
            ),
          ],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    final drawPos = Offset(
      anchor.dx - tp.width * 0.5,
      anchor.dy - 14.0 - eased * 24.0,
    );
    tp.paint(canvas, drawPos);
  }
}

void _paintRadialAura(
  Canvas canvas,
  Offset center,
  double radius,
  Color color, {
  required double alpha,
}) {
  final rect = Rect.fromCircle(center: center, radius: radius);
  canvas.drawCircle(
    center,
    radius,
    Paint()
      ..shader = RadialGradient(
        colors: [
          color.withValues(alpha: alpha),
          color.withValues(alpha: alpha * 0.35),
          Colors.transparent,
        ],
        stops: const [0.0, 0.55, 1.0],
      ).createShader(rect),
  );
}
