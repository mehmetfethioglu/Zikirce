import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';

import 'town_map_data.dart';

/// Holds decoded GPU images and metadata for the 2.5D town map, sprites, and occluders.
class LoadedTownAssets {
  LoadedTownAssets({
    required this.mapData,
    this.townMap,
    this.halilWalk,
    this.halilIdle,
    this.occluders = const {},
  });

  final TownMapData mapData;
  final ui.Image? townMap;
  final ui.Image? halilWalk;
  final ui.Image? halilIdle;
  final Map<String, ui.Image> occluders;

  void dispose() {
    townMap?.dispose();
    halilWalk?.dispose();
    halilIdle?.dispose();
    for (final img in occluders.values) {
      img.dispose();
    }
  }
}

/// Loads `assets/world_25d/town_map_data.json` and decodes pre-rendered WebP images.
abstract final class TownAssetLoader {
  static const String _jsonPath = 'assets/world_25d/town_map_data.json';

  static Future<LoadedTownAssets> load() async {
    TownMapData data = TownMapData.fallback;
    try {
      final rawJson = await rootBundle.loadString(_jsonPath);
      final decoded = jsonDecode(rawJson) as Map<String, dynamic>;
      data = TownMapData.fromJson(decoded);
    } catch (_) {
      return LoadedTownAssets(mapData: TownMapData.fallback);
    }

    final townMap = await _decodeAssetImage(data.mapAsset);
    final halilWalk = await _decodeAssetImage(data.halil.walkAsset);
    final halilIdle = await _decodeAssetImage(data.halil.idleAsset);

    final occImages = <String, ui.Image>{};
    for (final occ in data.occluders) {
      final img = await _decodeAssetImage(occ.asset);
      if (img != null) {
        occImages[occ.id] = img;
      }
    }

    return LoadedTownAssets(
      mapData: data,
      townMap: townMap,
      halilWalk: halilWalk,
      halilIdle: halilIdle,
      occluders: occImages,
    );
  }

  static Future<ui.Image?> _decodeAssetImage(String assetPath) async {
    try {
      final data = await rootBundle.load(assetPath);
      final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
      final frame = await codec.getNextFrame();
      codec.dispose();
      return frame.image;
    } catch (_) {
      return null;
    }
  }
}
