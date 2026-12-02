import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lugat/features/lobby/world_25d/halil_sprite_direction.dart';
import 'package:lugat/features/lobby/world_25d/town_camera_helper.dart';
import 'package:lugat/features/lobby/world_25d/town_map_data.dart';

void main() {
  group('Halil 8-direction sprite mapping', () {
    test('maps all 8 octants to 5 sprite rows with left-side mirroring', () {
      expect(directionFromVector(0, 1), HalilDirection.south);
      expect(directionFromVector(1, 1), HalilDirection.southEast);
      expect(directionFromVector(1, 0), HalilDirection.east);
      expect(directionFromVector(1, -1), HalilDirection.northEast);
      expect(directionFromVector(0, -1), HalilDirection.north);
      expect(directionFromVector(-1, 1), HalilDirection.southWest);
      expect(directionFromVector(-1, 0), HalilDirection.west);
      expect(directionFromVector(-1, -1), HalilDirection.northWest);

      expect(spriteRowFor(HalilDirection.south), (row: 0, flipX: false));
      expect(spriteRowFor(HalilDirection.southEast), (row: 1, flipX: false));
      expect(spriteRowFor(HalilDirection.east), (row: 2, flipX: false));
      expect(spriteRowFor(HalilDirection.northEast), (row: 3, flipX: false));
      expect(spriteRowFor(HalilDirection.north), (row: 4, flipX: false));

      expect(spriteRowFor(HalilDirection.southWest), (row: 1, flipX: true));
      expect(spriteRowFor(HalilDirection.west), (row: 2, flipX: true));
      expect(spriteRowFor(HalilDirection.northWest), (row: 3, flipX: true));
    });
  });

  group('TownMapData, Landmarks & TownRoadNavigator', () {
    test('loads 25 landmarks (23 medrese + balikligol daily27 + gobeklitepe) and routes cleanly',
        () async {
      final jsonFile = File('assets/world_25d/town_map_data.json');
      expect(await jsonFile.exists(), isTrue);

      final decoded =
          jsonDecode(await jsonFile.readAsString()) as Map<String, dynamic>;
      final data = TownMapData.fromJson(decoded);

      expect(data.buildings.length, 25);
      expect(data.medreseAnchors.length, 23);
      expect(
        data.buildings.where((b) => b.kind == TownLandmarkKind.daily27).single.id,
        'balikligol',
      );
      expect(
        data.buildings.where((b) => b.kind == TownLandmarkKind.monument).single.id,
        'gobeklitepe',
      );
      expect(data.occluders.length, 5);
      expect(await File(data.mapAsset).exists(), isTrue);
      expect(await File(data.halil.walkAsset).exists(), isTrue);
      expect(await File(data.halil.idleAsset).exists(), isTrue);
      for (final occ in data.occluders) {
        expect(await File(occ.asset).exists(), isTrue);
      }

      final nodeIds = {for (final n in data.nodes) n.id};
      for (final b in data.buildings) {
        expect(nodeIds.contains(b.doorNodeId), isTrue);
      }

      for (final targetId in [
        'kumbet_l1_d1',
        'kumbet_l1_d2',
        'cami',
        'harrankulliye',
        'rasathane',
        'balikligol',
        'gobeklitepe',
      ]) {
        final anchor = data.anchorById(targetId)!;
        expect(
          findTappedLandmark(tapNorm: anchor.baseOffset, landmarks: data.buildings)?.id,
          targetId,
        );
      }

      final nav = TownRoadNavigator(data);
      final kumbetStart = data.medreseAnchors.first.doorOffset;

      for (final targetId in [
        'door_balikligol',
        'door_rasathane',
        'door_gobeklitepe',
        'door_cami',
      ]) {
        final route = nav.findPath(kumbetStart, targetId);
        expect(route.length, greaterThanOrEqualTo(3));
        final target = data.nodes.firstWhere((n) => n.id == targetId).offset;
        expect((route.last - target).distance, lessThan(1e-5));
      }

      final clamped = nav.clampToWalkable(const Offset(0.01, 0.99));
      expect(clamped.dx, inInclusiveRange(0.06, 0.94));
      expect(clamped.dy, inInclusiveRange(0.08, 0.92));
    });
  });

  group('Town camera bounds, follow zoom & walk pacing', () {
    test('centers portrait viewport at scale 1.0 with zero vertical void and clamps drags', () {
      const vw = 390.0;
      const vh = 844.0;
      const mapW = vw;
      const mapH = vh;

      final centered = computeCenteredTownMatrix(
        viewportW: vw,
        viewportH: vh,
        mapW: mapW,
        mapH: mapH,
      );
      expect(centered.getMaxScaleOnAxis(), 1.0);
      expect(centered.storage[13], 0.0);
      expect(centered.storage[12], inInclusiveRange(vw - mapW, 0.0));

      final overPanned = Matrix4.diagonal3Values(1.0, 1.0, 1.0)
        ..setTranslationRaw(500.0, -300.0, 0.0);
      final clamped = clampTownMatrix(
        overPanned,
        viewportW: vw,
        viewportH: vh,
        mapW: mapW,
        mapH: mapH,
      );
      expect(clamped.storage[12], 0.0);
      expect(clamped.storage[13], 0.0);

      final zoomed = lerpTownCameraToFollow(
        startMatrix: centered,
        halilNorm: const Offset(0.47, 0.31),
        zoomT: 1.0,
        targetScale: 1.90,
        viewportW: vw,
        viewportH: vh,
        mapW: mapW,
        mapH: mapH,
      );
      final scale = zoomed.getMaxScaleOnAxis();
      expect(scale, closeTo(1.90, 0.01));
      expect(zoomed.storage[12], inInclusiveRange(vw - mapW * scale, 0.0));
      expect(zoomed.storage[13], inInclusiveRange(vh - mapH * scale, 0.0));
    });

    test('computes unhurried walk durations between 900ms and 4200ms', () {
      expect(computeWalkDurationMs(0.02), 900);
      expect(computeWalkDurationMs(0.25), greaterThanOrEqualTo(1500));
      expect(computeWalkDurationMs(2.0), 4200);
    });

    test('fits all 25 landmarks horizontally and spreads vertically across portrait viewport', () async {
      final jsonFile = File('assets/world_25d/town_map_data.json');
      final decoded = jsonDecode(await jsonFile.readAsString()) as Map<String, dynamic>;
      final data = TownMapData.fromJson(decoded);
      final aspect = data.mapWidth / data.mapHeight;

      const portrait = Size(390, 844);
      final townRect = computeTownRect(portrait, aspect);
      var minY = double.infinity;
      var maxY = double.negativeInfinity;
      for (final b in data.buildings) {
        final stagePt = normToStage(b.baseOffset, townRect);
        expect(stagePt.dx, inInclusiveRange(0.0, portrait.width));
        if (stagePt.dy < minY) minY = stagePt.dy;
        if (stagePt.dy > maxY) maxY = stagePt.dy;
        final roundTrip = stageToNorm(stagePt, townRect);
        expect((roundTrip - b.baseOffset).distance, lessThan(1e-5));
      }
      expect(minY, lessThan(portrait.height * 0.28));
      expect(maxY, greaterThan(portrait.height * 0.72));

      const landscape = Size(800, 600);
      final landRect = computeTownRect(landscape, aspect);
      expect(landRect.top, 0.0);
      expect(landRect.height, landscape.height);
    });
  });
}
