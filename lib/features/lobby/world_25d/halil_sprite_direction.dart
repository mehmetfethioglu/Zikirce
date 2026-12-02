import 'dart:math' as math;
import 'dart:ui';

/// Eight planar movement directions mapped onto five rendered sprite-sheet rows
/// (S, SE, E, NE, N) with horizontal mirroring for SW, W, NW.
enum HalilDirection {
  south,
  southEast,
  east,
  northEast,
  north,
  southWest,
  west,
  northWest,
}

/// Converts a 2D movement vector in Flutter screen coordinates (+x East, +y South)
/// to the closest octant direction.
HalilDirection directionFromVector(double dx, double dy) {
  if (dx * dx + dy * dy < 1e-8) {
    return HalilDirection.south;
  }
  final deg = math.atan2(dy, dx) * 180.0 / math.pi;
  // E: 0, SE: 45, S: 90, SW: 135, W: +/-180, NW: -135, N: -90, NE: -45
  if (deg >= -22.5 && deg < 22.5) return HalilDirection.east;
  if (deg >= 22.5 && deg < 67.5) return HalilDirection.southEast;
  if (deg >= 67.5 && deg < 112.5) return HalilDirection.south;
  if (deg >= 112.5 && deg < 157.5) return HalilDirection.southWest;
  if (deg >= 157.5 || deg < -157.5) return HalilDirection.west;
  if (deg >= -157.5 && deg < -112.5) return HalilDirection.northWest;
  if (deg >= -112.5 && deg < -67.5) return HalilDirection.north;
  return HalilDirection.northEast;
}

/// Maps all 8 octants to the 5 rendered sprite-sheet rows and whether X-flip applies.
({int row, bool flipX}) spriteRowFor(HalilDirection dir) {
  switch (dir) {
    case HalilDirection.south:
      return (row: 0, flipX: false);
    case HalilDirection.southEast:
      return (row: 1, flipX: false);
    case HalilDirection.east:
      return (row: 2, flipX: false);
    case HalilDirection.northEast:
      return (row: 3, flipX: false);
    case HalilDirection.north:
      return (row: 4, flipX: false);
    case HalilDirection.southWest:
      return (row: 1, flipX: true);
    case HalilDirection.west:
      return (row: 2, flipX: true);
    case HalilDirection.northWest:
      return (row: 3, flipX: true);
  }
}

/// Computes the exact pixel crop rectangle in the sprite sheet for [dir] and [frameIndex].
Rect spriteSourceRect({
  required HalilDirection dir,
  required int frameIndex,
  required int frameWidth,
  required int frameHeight,
}) {
  final mapping = spriteRowFor(dir);
  final left = (frameIndex * frameWidth).toDouble();
  final top = (mapping.row * frameHeight).toDouble();
  return Rect.fromLTWH(
    left,
    top,
    frameWidth.toDouble(),
    frameHeight.toDouble(),
  );
}
