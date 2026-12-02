import 'dart:math' as math;
import 'dart:ui';

import 'town_map_data.dart';

/// Undirected Euclidean-weighted road graph navigator in normalized [0..1] map coordinates.
class TownRoadNavigator {
  TownRoadNavigator(this.data)
      : _nodeMap = {for (final n in data.nodes) n.id: n},
        _adj = {for (final n in data.nodes) n.id: <String>[]} {
    for (final edge in data.edges) {
      if (edge.length < 2) continue;
      final a = edge[0];
      final b = edge[1];
      if (_adj.containsKey(a) && _adj.containsKey(b)) {
        _adj[a]!.add(b);
        _adj[b]!.add(a);
      }
    }
  }

  final TownMapData data;
  final Map<String, TownNode> _nodeMap;
  final Map<String, List<String>> _adj;

  String nearestNodeId(Offset pt) {
    var bestId = data.nodes.first.id;
    var bestDist = double.infinity;
    for (final node in data.nodes) {
      final d = (node.offset - pt).distance;
      if (d < bestDist) {
        bestDist = d;
        bestId = node.id;
      }
    }
    return bestId;
  }

  List<Offset> findPath(Offset fromNorm, String targetNodeId) {
    if (!_nodeMap.containsKey(targetNodeId) || data.nodes.isEmpty) {
      return [fromNorm];
    }
    final startId = nearestNodeId(fromNorm);
    final dist = <String, double>{for (final id in _nodeMap.keys) id: double.infinity};
    final prev = <String, String?>{};
    final unvisited = _nodeMap.keys.toSet();
    dist[startId] = 0.0;

    while (unvisited.isNotEmpty) {
      String? current;
      var best = double.infinity;
      for (final id in unvisited) {
        final d = dist[id]!;
        if (d < best) {
          best = d;
          current = id;
        }
      }
      if (current == null || current == targetNodeId || best.isInfinite) break;
      unvisited.remove(current);

      final curPt = _nodeMap[current]!.offset;
      for (final nbr in _adj[current] ?? const <String>[]) {
        if (!unvisited.contains(nbr)) continue;
        final alt = best + (_nodeMap[nbr]!.offset - curPt).distance;
        if (alt < dist[nbr]!) {
          dist[nbr] = alt;
          prev[nbr] = current;
        }
      }
    }

    final route = <Offset>[];
    String? trace = targetNodeId;
    while (trace != null) {
      final node = _nodeMap[trace];
      if (node != null) route.add(node.offset);
      trace = prev[trace];
    }
    final ordered = route.reversed.toList();
    if (ordered.isEmpty) return [fromNorm, _nodeMap[targetNodeId]!.offset];
    if ((ordered.first - fromNorm).distance > 0.008) {
      ordered.insert(0, fromNorm);
    }
    return ordered;
  }

  Offset clampToWalkable(Offset candidateNorm, {double maxDist = 0.085}) {
    final bounded = Offset(
      candidateNorm.dx.clamp(0.06, 0.94),
      candidateNorm.dy.clamp(0.08, 0.92),
    );
    var closest = bounded;
    var bestDist = double.infinity;

    for (final edge in data.edges) {
      if (edge.length < 2) continue;
      final a = _nodeMap[edge[0]]?.offset;
      final b = _nodeMap[edge[1]]?.offset;
      if (a == null || b == null) continue;
      final proj = _projectToSegment(bounded, a, b);
      final d = (bounded - proj).distance;
      if (d < bestDist) {
        bestDist = d;
        closest = proj;
      }
    }

    if (bestDist <= maxDist || bestDist.isInfinite) {
      return bounded;
    }
    final dir = bounded - closest;
    final len = dir.distance;
    if (len < 1e-6) return closest;
    return closest + (dir / len) * maxDist;
  }

  double polylineLength(List<Offset> points) {
    var total = 0.0;
    for (var i = 1; i < points.length; i++) {
      total += (points[i] - points[i - 1]).distance;
    }
    return total;
  }

  ({Offset position, Offset tangent}) samplePolylineAt(
    List<Offset> points,
    double t,
  ) {
    if (points.isEmpty) return (position: Offset.zero, tangent: const Offset(0, 1));
    if (points.length == 1) {
      return (position: points.first, tangent: const Offset(0, 1));
    }
    final total = polylineLength(points);
    if (total < 1e-6) {
      return (position: points.last, tangent: const Offset(0, 1));
    }
    final targetDist = t.clamp(0.0, 1.0) * total;
    var acc = 0.0;
    for (var i = 1; i < points.length; i++) {
      final seg = points[i] - points[i - 1];
      final segLen = seg.distance;
      if (acc + segLen >= targetDist || i == points.length - 1) {
        final localT = segLen > 1e-6 ? ((targetDist - acc) / segLen).clamp(0.0, 1.0) : 1.0;
        final pos = Offset.lerp(points[i - 1], points[i], localT)!;
        final tangent = segLen > 1e-6 ? seg / segLen : const Offset(0, 1);
        return (position: pos, tangent: tangent);
      }
      acc += segLen;
    }
    final lastSeg = points.last - points[points.length - 2];
    final lastLen = math.max(1e-6, lastSeg.distance);
    return (position: points.last, tangent: lastSeg / lastLen);
  }

  static Offset _projectToSegment(Offset p, Offset a, Offset b) {
    final ab = b - a;
    final denom = ab.dx * ab.dx + ab.dy * ab.dy;
    if (denom < 1e-8) return a;
    final t = ((p.dx - a.dx) * ab.dx + (p.dy - a.dy) * ab.dy) / denom;
    return a + ab * t.clamp(0.0, 1.0);
  }
}
