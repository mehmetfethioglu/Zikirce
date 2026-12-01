import 'dart:math' as math;
import 'package:flutter/material.dart';

class QiblaVec3 {
  final double x;
  final double y;
  final double z;

  const QiblaVec3(this.x, this.y, this.z);

  QiblaVec3 operator +(QiblaVec3 o) => QiblaVec3(x + o.x, y + o.y, z + o.z);
  QiblaVec3 operator -(QiblaVec3 o) => QiblaVec3(x - o.x, y - o.y, z - o.z);
  QiblaVec3 operator *(double s) => QiblaVec3(x * s, y * s, z * s);

  double dot(QiblaVec3 o) => x * o.x + y * o.y + z * o.z;

  QiblaVec3 cross(QiblaVec3 o) => QiblaVec3(
        y * o.z - z * o.y,
        z * o.x - x * o.z,
        x * o.y - y * o.x,
      );

  double get length => math.sqrt(x * x + y * y + z * z);

  QiblaVec3 normalized() {
    final len = length;
    if (len < 1e-6) return const QiblaVec3(0, 0, 1);
    return QiblaVec3(x / len, y / len, z / len);
  }
}

class QiblaProjectedPoint {
  final Offset offset;
  final double depth;

  const QiblaProjectedPoint(this.offset, this.depth);
}

class QiblaFace3D {
  final List<Offset> points;
  final double depth;
  final Color fill;
  final Color? stroke;
  final double strokeWidth;

  const QiblaFace3D({
    required this.points,
    required this.depth,
    required this.fill,
    this.stroke,
    this.strokeWidth = 0.55,
  });
}

class QiblaLoftRing {
  final double z;
  final double rx;
  final double ry;
  final double pleatAmp;
  final Color bandColor;

  const QiblaLoftRing({
    required this.z,
    required this.rx,
    required this.ry,
    required this.bandColor,
    this.pleatAmp = 0.0,
  });
}

typedef QiblaProjectFn = QiblaProjectedPoint Function(
  QiblaVec3 world, {
  double depthBias,
});

class Qibla3DProjection {
  static const double degToRad = math.pi / 180.0;
  static const double ringRadius = 1.66;
  static const double kaabaRadius = 1.50;

  final QiblaVec3 cameraTarget;
  final double cameraDist;
  final double focalLength;
  final Offset center;
  final double cosYaw;
  final double sinYaw;
  final double cosPitch;
  final double sinPitch;

  const Qibla3DProjection({
    required this.cameraTarget,
    required this.cameraDist,
    required this.focalLength,
    required this.center,
    required this.cosYaw,
    required this.sinYaw,
    required this.cosPitch,
    required this.sinPitch,
  });

  factory Qibla3DProjection.fromScene(Size size, double cameraOrbitProgress) {
    const cameraYawRad = 0.0;
    final cameraPitchRad = (37.0 - 14.0 * cameraOrbitProgress) * degToRad;
    return Qibla3DProjection(
      cameraTarget: QiblaVec3(
        0.0,
        0.16 + 0.12 * cameraOrbitProgress,
        0.30 + 0.06 * cameraOrbitProgress,
      ),
      cameraDist: 4.75 - 0.70 * cameraOrbitProgress,
      focalLength: math.min(size.width, size.height) * 0.98,
      center: Offset(
        size.width * 0.5,
        size.height * (0.53 + 0.01 * cameraOrbitProgress),
      ),
      cosYaw: math.cos(cameraYawRad),
      sinYaw: math.sin(cameraYawRad),
      cosPitch: math.cos(cameraPitchRad),
      sinPitch: math.sin(cameraPitchRad),
    );
  }

  QiblaProjectedPoint project(QiblaVec3 world, {double depthBias = 0.0}) {
    final dx = world.x - cameraTarget.x;
    final dy = world.y - cameraTarget.y;
    final dz = world.z - cameraTarget.z;
    final x1 = dx * cosYaw - dy * sinYaw;
    final y1 = dx * sinYaw + dy * cosYaw;
    final y2 = y1 * cosPitch - dz * sinPitch;
    final z2 = y1 * sinPitch + dz * cosPitch;
    final depth = math.max(0.45, cameraDist + y2);
    final scale = focalLength / depth;
    return QiblaProjectedPoint(
      Offset(center.dx + x1 * scale, center.dy - z2 * scale),
      depth + depthBias,
    );
  }
}

Color shadeQiblaColor(Color base, QiblaVec3 normal, QiblaVec3 lightDir) {
  final diff = normal.normalized().dot(lightDir).clamp(-0.35, 1.0);
  final factor = (0.56 + diff * 0.44).clamp(0.32, 1.12);
  final r = (base.r * 255.0 * factor).clamp(0, 255).round();
  final g = (base.g * 255.0 * factor).clamp(0, 255).round();
  final b = (base.b * 255.0 * factor).clamp(0, 255).round();
  return Color.fromARGB((base.a * 255.0).round(), r, g, b);
}

bool isQiblaBackface(Offset a, Offset b, Offset c) {
  final area2 = (b.dx - a.dx) * (c.dy - a.dy) - (b.dy - a.dy) * (c.dx - a.dx);
  return area2 > 0;
}

void drawQiblaTextLabel(
  Canvas canvas, {
  required String text,
  required Offset center,
  required Color color,
  required double fontSize,
  required FontWeight fontWeight,
}) {
  final tp = TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(
        color: color,
        fontSize: fontSize,
        fontWeight: fontWeight,
        letterSpacing: 0.2,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();

  tp.paint(
    canvas,
    Offset(center.dx - tp.width * 0.5, center.dy - tp.height * 0.5),
  );
}
