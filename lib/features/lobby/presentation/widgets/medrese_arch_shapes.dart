import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../domain/medrese_catalog.dart';

/// Vector architectural silhouettes for all 23 historical Medrese styles
/// rendered in 3D isometric perspective.
abstract final class MedreseArchShapes {
  static void paintArchitecture({
    required Canvas canvas,
    required Offset roofCenter,
    required double unit,
    required MedreseArchStyle style,
    required Color wallLight,
    required Color wallDark,
    required Color roofColor,
    required Color domeColor,
    required Color accentColor,
    required Color trimColor,
  }) {
    final p = _ArchP(unit, wallLight, wallDark, roofColor, domeColor, accentColor, trimColor);
    switch (style) {
      case MedreseArchStyle.courtyardArch:
        _cone(canvas, p, roofCenter + Offset(-unit * 0.14, -unit * 0.04), unit * 0.72, unit * 0.42, fill: accentColor);
        _minaret(canvas, p, roofCenter + Offset(unit * 0.34, unit * 0.04), unit * 0.68, unit * 0.17);
        _dome(canvas, p, roofCenter + Offset(unit * 0.02, unit * 0.08), unit * 0.18, unit * 0.16);
      case MedreseArchStyle.tripleMinaret:
        _minaret(canvas, p, roofCenter + Offset(-unit * 0.34, 0), unit * 0.64, unit * 0.12);
        _minaret(canvas, p, roofCenter + Offset(0, -unit * 0.08), unit * 0.76, unit * 0.13);
        _minaret(canvas, p, roofCenter + Offset(unit * 0.34, unit * 0.02), unit * 0.60, unit * 0.12);
        _dome(canvas, p, roofCenter + Offset(-unit * 0.14, unit * 0.06), unit * 0.20, unit * 0.18);
        _dome(canvas, p, roofCenter + Offset(unit * 0.16, unit * 0.08), unit * 0.18, unit * 0.16);
      case MedreseArchStyle.seljukPortal:
        _pishtaq(canvas, p, roofCenter + Offset(0, unit * 0.14), unit * 0.42, unit * 0.56);
        _dome(canvas, p, roofCenter + Offset(-unit * 0.28, unit * 0.06), unit * 0.18, unit * 0.16);
        _dome(canvas, p, roofCenter + Offset(unit * 0.28, unit * 0.06), unit * 0.18, unit * 0.16);
      case MedreseArchStyle.closedDome:
        _dome(canvas, p, roofCenter + Offset(0, unit * 0.02), unit * 0.42, unit * 0.36);
        canvas.drawCircle(roofCenter + Offset(0, -unit * 0.22), unit * 0.11, Paint()..color = trimColor);
      case MedreseArchStyle.carvedGate:
        _pishtaq(canvas, p, roofCenter + Offset(-unit * 0.08, unit * 0.12), unit * 0.46, unit * 0.62, archFill: roofColor);
        _cone(canvas, p, roofCenter + Offset(unit * 0.26, unit * 0.04), unit * 0.28, unit * 0.34);
      case MedreseArchStyle.turquoiseDome:
        _dome(canvas, p, roofCenter + Offset(0, unit * 0.02), unit * 0.38, unit * 0.34, fill: accentColor);
        canvas.drawCircle(roofCenter + Offset(0, -unit * 0.08), unit * 0.10, Paint()..color = trimColor.withValues(alpha: 0.9));
        _pishtaq(canvas, p, roofCenter + Offset(-unit * 0.24, unit * 0.16), unit * 0.24, unit * 0.36);
      case MedreseArchStyle.tiledIwan:
        _pishtaq(canvas, p, roofCenter + Offset(unit * 0.04, unit * 0.10), unit * 0.44, unit * 0.58, archFill: accentColor);
        _dome(canvas, p, roofCenter + Offset(-unit * 0.28, unit * 0.06), unit * 0.16, unit * 0.14, fill: accentColor);
      case MedreseArchStyle.flutedMinaret:
        _dome(canvas, p, roofCenter + Offset(-unit * 0.14, unit * 0.06), unit * 0.30, unit * 0.24);
        _minaret(canvas, p, roofCenter + Offset(unit * 0.24, unit * 0.04), unit * 0.92, unit * 0.16, turquoise: true);
      case MedreseArchStyle.twinTurquoiseMinarets:
        _pishtaq(canvas, p, roofCenter + Offset(0, unit * 0.14), unit * 0.40, unit * 0.54, archFill: accentColor);
        _minaret(canvas, p, roofCenter + Offset(-unit * 0.28, unit * 0.04), unit * 0.78, unit * 0.13, turquoise: true);
        _minaret(canvas, p, roofCenter + Offset(unit * 0.28, unit * 0.04), unit * 0.78, unit * 0.13, turquoise: true);
      case MedreseArchStyle.octagonalDrum:
        _cone(canvas, p, roofCenter + Offset(-unit * 0.28, unit * 0.06), unit * 0.26, unit * 0.36);
        _cone(canvas, p, roofCenter + Offset(unit * 0.28, unit * 0.06), unit * 0.26, unit * 0.36);
        _dome(canvas, p, roofCenter + Offset(0, unit * 0.04), unit * 0.22, unit * 0.20, fill: accentColor);
      case MedreseArchStyle.erzurumTwinTower:
        _cone(canvas, p, roofCenter + Offset(0, -unit * 0.06), unit * 0.36, unit * 0.46, fill: roofColor);
        _minaret(canvas, p, roofCenter + Offset(-unit * 0.26, unit * 0.08), unit * 0.76, unit * 0.15);
        _minaret(canvas, p, roofCenter + Offset(unit * 0.26, unit * 0.08), unit * 0.76, unit * 0.15);
      case MedreseArchStyle.observatoryTower:
        _dome(canvas, p, roofCenter + Offset(-unit * 0.10, unit * 0.04), unit * 0.34, unit * 0.30);
        _minaret(canvas, p, roofCenter + Offset(unit * 0.30, unit * 0.04), unit * 0.84, unit * 0.16, spiral: true);
      case MedreseArchStyle.conicalKumbet:
        _cone(canvas, p, roofCenter + Offset(unit * 0.08, unit * 0.04), unit * 0.42, unit * 0.56, fill: accentColor);
        _minaret(canvas, p, roofCenter + Offset(-unit * 0.28, unit * 0.06), unit * 0.62, unit * 0.13);
      case MedreseArchStyle.earlyOttomanU:
        _dome(canvas, p, roofCenter + Offset(-unit * 0.26, unit * 0.08), unit * 0.18, unit * 0.16);
        _dome(canvas, p, roofCenter + Offset(0, -unit * 0.04), unit * 0.22, unit * 0.20, fill: accentColor);
        _dome(canvas, p, roofCenter + Offset(unit * 0.26, unit * 0.08), unit * 0.18, unit * 0.16);
      case MedreseArchStyle.emeraldVault:
        _dome(canvas, p, roofCenter + Offset(0, unit * 0.02), unit * 0.34, unit * 0.32, fill: accentColor);
        _dome(canvas, p, roofCenter + Offset(-unit * 0.28, unit * 0.12), unit * 0.14, unit * 0.12);
        _dome(canvas, p, roofCenter + Offset(unit * 0.28, unit * 0.12), unit * 0.14, unit * 0.12);
      case MedreseArchStyle.samarkandPishtaqs:
        _pishtaq(canvas, p, roofCenter + Offset(0, unit * 0.12), unit * 0.44, unit * 0.66, archFill: accentColor);
        _dome(canvas, p, roofCenter + Offset(-unit * 0.28, -unit * 0.02), unit * 0.20, unit * 0.24, fill: accentColor);
        _dome(canvas, p, roofCenter + Offset(unit * 0.28, -unit * 0.02), unit * 0.20, unit * 0.24, fill: accentColor);
      case MedreseArchStyle.spiralMinaret:
        _dome(canvas, p, roofCenter + Offset(-unit * 0.10, unit * 0.04), unit * 0.34, unit * 0.30);
        _minaret(canvas, p, roofCenter + Offset(unit * 0.28, unit * 0.04), unit * 0.88, unit * 0.14, spiral: true);
      case MedreseArchStyle.eightDomes:
        for (var i = 0; i < 4; i++) {
          final dx = -unit * 0.30 + i * unit * 0.20;
          final dy = i.isEven ? -unit * 0.04 : unit * 0.08;
          _dome(canvas, p, roofCenter + Offset(dx, dy), unit * 0.15, unit * 0.14, finial: i == 1 || i == 2);
        }
      case MedreseArchStyle.shifaCourtyard:
        _dome(canvas, p, roofCenter + Offset(0, unit * 0.02), unit * 0.34, unit * 0.30, fill: accentColor);
        _dome(canvas, p, roofCenter + Offset(-unit * 0.26, unit * 0.10), unit * 0.15, unit * 0.14);
        _minaret(canvas, p, roofCenter + Offset(unit * 0.30, unit * 0.06), unit * 0.72, unit * 0.11);
      case MedreseArchStyle.sinanGrandDome:
        _minaret(canvas, p, roofCenter + Offset(-unit * 0.36, 0), unit * 0.76, unit * 0.09);
        _minaret(canvas, p, roofCenter + Offset(unit * 0.36, 0), unit * 0.76, unit * 0.09);
        _dome(canvas, p, roofCenter + Offset(-unit * 0.20, unit * 0.08), unit * 0.20, unit * 0.18);
        _dome(canvas, p, roofCenter + Offset(unit * 0.20, unit * 0.08), unit * 0.20, unit * 0.18);
        _dome(canvas, p, roofCenter + Offset(0, -unit * 0.02), unit * 0.34, unit * 0.32, fill: accentColor);
      case MedreseArchStyle.mountainCitadel:
        _paintCitadel(canvas, p, roofCenter);
      case MedreseArchStyle.neoOttomanFacade:
        _paintNeoOttoman(canvas, p, roofCenter);
      case MedreseArchStyle.modernGlassDome:
        _paintGlassDome(canvas, p, roofCenter);
    }
  }

  static void _paintCitadel(Canvas canvas, _ArchP p, Offset c) {
    for (var i = -2; i <= 2; i++) {
      canvas.drawRect(
        Rect.fromCenter(center: c + Offset(i * p.u * 0.15, p.u * 0.08), width: p.u * 0.09, height: p.u * 0.12),
        Paint()..color = p.wl,
      );
    }
    _dome(canvas, p, c + Offset(-p.u * 0.10, p.u * 0.02), p.u * 0.24, p.u * 0.22);
    _minaret(canvas, p, c + Offset(p.u * 0.26, p.u * 0.06), p.u * 0.72, p.u * 0.12);
  }

  static void _paintNeoOttoman(Canvas canvas, _ArchP p, Offset c) {
    final gable = Path()
      ..moveTo(c.dx - p.u * 0.42, c.dy + p.u * 0.10)
      ..lineTo(c.dx, c.dy - p.u * 0.24)
      ..lineTo(c.dx + p.u * 0.42, c.dy + p.u * 0.10)
      ..close();
    canvas.drawPath(gable, Paint()..color = p.rc);
    _dome(canvas, p, c + Offset(0, -p.u * 0.14), p.u * 0.18, p.u * 0.16, fill: p.ac);
  }

  static void _paintGlassDome(Canvas canvas, _ArchP p, Offset c) {
    final rect = Rect.fromCenter(center: c + Offset(0, p.u * 0.02), width: p.u * 0.72, height: p.u * 0.58);
    canvas.drawOval(
      rect,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.3, -0.4),
          colors: [Color.lerp(p.ac, Colors.white, 0.65)!, p.ac],
        ).createShader(rect),
    );
    for (var a = -2; a <= 2; a++) {
      canvas.drawArc(
        Rect.fromCenter(
          center: c + Offset(a * p.u * 0.11, p.u * 0.02),
          width: math.max(4.0, p.u * 0.34 - a.abs() * p.u * 0.05),
          height: p.u * 0.56,
        ),
        0,
        math.pi * 2,
        false,
        Paint()
          ..color = p.tc.withValues(alpha: 0.45)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0,
      );
    }
  }

  static void _dome(Canvas canvas, _ArchP p, Offset c, double rx, double ry, {Color? fill, bool finial = true}) {
    final base = fill ?? p.dc;
    final rect = Rect.fromCenter(center: c, width: rx * 2, height: ry * 2);
    canvas.drawOval(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color.lerp(base, Colors.white, 0.28)!, base, Color.lerp(base, Colors.black, 0.22)!],
        ).createShader(rect),
    );
    canvas.drawOval(
      rect,
      Paint()
        ..color = p.tc.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );
    if (finial) {
      final top = Offset(c.dx, c.dy - ry - p.u * 0.16);
      canvas.drawLine(Offset(c.dx, c.dy - ry + 1), top, Paint()..color = p.tc..strokeWidth = 1.6);
      canvas.drawArc(
        Rect.fromCircle(center: top, radius: p.u * 0.06),
        math.pi * 0.25,
        math.pi * 1.35,
        false,
        Paint()
          ..color = p.tc
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  static void _minaret(Canvas canvas, _ArchP p, Offset base, double h, double w, {bool turquoise = false, bool spiral = false}) {
    final col = turquoise ? p.ac : p.wl;
    final r = Rect.fromLTWH(base.dx - w / 2, base.dy - h, w, h);
    canvas.drawRRect(
      RRect.fromRectAndRadius(r, Radius.circular(w * 0.45)),
      Paint()..shader = LinearGradient(colors: [col, Color.lerp(col, p.wd, 0.35)!]).createShader(r),
    );
    if (spiral) {
      for (var i = 1; i <= 4; i++) {
        final y = base.dy - h * (i * 0.2);
        canvas.drawLine(Offset(base.dx - w * 0.45, y + 1.5), Offset(base.dx + w * 0.45, y - 1.5), Paint()..color = p.tc.withValues(alpha: 0.8)..strokeWidth = 1.2);
      }
    }
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(base.dx, base.dy - h * 0.72), width: w * 1.45, height: p.u * 0.09), const Radius.circular(3)),
      Paint()..color = p.tc,
    );
    final cone = Path()
      ..moveTo(base.dx - w * 0.52, base.dy - h + 1)
      ..lineTo(base.dx, base.dy - h - p.u * 0.24)
      ..lineTo(base.dx + w * 0.52, base.dy - h + 1)
      ..close();
    canvas.drawPath(cone, Paint()..color = p.dc);
  }

  static void _pishtaq(Canvas canvas, _ArchP p, Offset center, double w, double h, {Color? archFill}) {
    final rect = Rect.fromLTWH(center.dx - w / 2, center.dy - h, w, h);
    canvas.drawRRect(RRect.fromRectAndRadius(rect, const Radius.circular(3)), Paint()..color = archFill ?? p.ac);
    final niche = RRect.fromRectAndCorners(
      Rect.fromLTWH(center.dx - w * 0.3, center.dy - h * 0.72, w * 0.6, h * 0.72),
      topLeft: Radius.circular(w * 0.3),
      topRight: Radius.circular(w * 0.3),
    );
    canvas.drawRRect(niche, Paint()..color = p.wd);
  }

  static void _cone(Canvas canvas, _ArchP p, Offset base, double w, double h, {Color? fill}) {
    final path = Path()
      ..moveTo(base.dx - w / 2, base.dy)
      ..lineTo(base.dx, base.dy - h)
      ..lineTo(base.dx + w / 2, base.dy)
      ..close();
    canvas.drawPath(path, Paint()..color = fill ?? p.dc);
    canvas.drawCircle(Offset(base.dx, base.dy - h), p.u * 0.045, Paint()..color = p.tc);
  }
}

class _ArchP {
  const _ArchP(this.u, this.wl, this.wd, this.rc, this.dc, this.ac, this.tc);
  final double u;
  final Color wl, wd, rc, dc, ac, tc;
}
