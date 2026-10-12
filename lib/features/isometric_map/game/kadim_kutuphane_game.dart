import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:lugat/features/isometric_map/game/components/isometric_tile_map_component.dart';
import 'package:lugat/features/isometric_map/game/components/mascot_component.dart';

class KadimKutuphaneGame extends FlameGame with TapCallbacks {
  final Set<String> unlockedMascots;
  final bool isDark;
  final int bookshelfLevel;
  final int bookshelfStyle;
  final int deskLevel;
  final int deskStyle;
  final int carpetLevel;
  final int carpetStyle;
  final Function(String mascotName, String quote) onMascotTapped;
  final Function(String objectId, String objectName)? onObjectTapped;
  final String harran3dScenePath;

  KadimKutuphaneGame({
    required this.unlockedMascots,
    required this.isDark,
    required this.bookshelfLevel,
    required this.bookshelfStyle,
    required this.deskLevel,
    required this.deskStyle,
    required this.carpetLevel,
    required this.carpetStyle,
    required this.onMascotTapped,
    this.onObjectTapped,
    this.harran3dScenePath = 'assets/models/harran_ruins_3d.glb',
  });

  @override
  Color backgroundColor() => Colors.transparent;

  @override
  Future<void> onLoad() async {
    await super.onLoad();

    final isRuined = bookshelfLevel == 1 && deskLevel == 1;

    // 1. Render Isometric Grid Component
    add(
      LibraryIsometricGridComponent(
        bookshelfLevel: bookshelfLevel,
        bookshelfStyle: bookshelfStyle,
        deskLevel: deskLevel,
        deskStyle: deskStyle,
        carpetLevel: carpetLevel,
        carpetStyle: carpetStyle,
        isDark: isDark,
      )..size = size,
    );

    // 2. Interactive 3D Modular Structure Components rendered directly on the map
    if (onObjectTapped != null) {
      // 2.1 Harran Külliyesi & Kadim Akademi Binası
      add(
        InteractiveSceneObjectComponent(
          objectId: 'harran_kulliyesi',
          iconSymbol: '🏛️',
          title: 'Harran Külliyesi & Kadim Akademi',
          imagePath: 'assets/images/harran_kulliyesi_3d.png',
          accentColor: const Color(0xFFF59E0B),
          position: Vector2(size.x * 0.42, size.y * 0.22),
          size: Vector2(110, 100),
          onTapObject: (id, title) => onObjectTapped!(id, title),
          isRuined: isRuined,
        ),
      );

      // 2.2 Harran Kümbet Evleri
      add(
        InteractiveSceneObjectComponent(
          objectId: 'kumbet_evler',
          iconSymbol: '🛖',
          title: 'Harran Kümbet Evleri',
          imagePath: 'assets/images/kumbet_evler_3d.png',
          accentColor: const Color(0xFFD97706),
          position: Vector2(size.x * 0.22, size.y * 0.42),
          size: Vector2(110, 100),
          onTapObject: (id, title) => onObjectTapped!(id, title),
          isRuined: isRuined,
        ),
      );

      // 2.3 Astronomi Gözlemevi & Usturlap
      add(
        InteractiveSceneObjectComponent(
          objectId: 'usturlap_gozlemevi',
          iconSymbol: '🔭',
          title: 'Astronomi Gözlemevi & Usturlap',
          imagePath: 'assets/images/usturlap_gozlemevi_3d.png',
          accentColor: const Color(0xFF8B5CF6),
          position: Vector2(size.x * 0.78, size.y * 0.30),
          size: Vector2(110, 100),
          onTapObject: (id, title) => onObjectTapped!(id, title),
          isRuined: isRuined,
        ),
      );

      // 2.4 Kadim Kitaplık
      add(
        InteractiveSceneObjectComponent(
          objectId: 'kadim_kitaplik',
          iconSymbol: '📚',
          title: 'Kadim Kitaplık',
          imagePath: 'assets/images/kadim_kitaplik_3d.png',
          accentColor: const Color(0xFF10B981),
          position: Vector2(size.x * 0.32, size.y * 0.58),
          size: Vector2(100, 90),
          onTapObject: (id, title) => onObjectTapped!(id, title),
          isRuined: isRuined,
        ),
      );

      // 2.5 Saray Çalışma Masası
      add(
        InteractiveSceneObjectComponent(
          objectId: 'calisma_masasi',
          iconSymbol: '✍️',
          title: 'Saray Çalışma Masası',
          imagePath: 'assets/images/calisma_masasi_3d.png',
          accentColor: const Color(0xFF3B82F6),
          position: Vector2(size.x * 0.50, size.y * 0.68),
          size: Vector2(100, 90),
          onTapObject: (id, title) => onObjectTapped!(id, title),
          isRuined: isRuined,
        ),
      );

      // 2.6 Kadim Taş Yol & Avlu (Halı yerine)
      add(
        InteractiveSceneObjectComponent(
          objectId: 'kadim_yol_cevre',
          iconSymbol: '🛣️',
          title: 'Kadim Taş Yol & Avlu',
          imagePath: 'assets/images/kadim_yol_cevre_3d.png',
          accentColor: const Color(0xFFEC4899),
          position: Vector2(size.x * 0.50, size.y * 0.82),
          size: Vector2(110, 90),
          onTapObject: (id, title) => onObjectTapped!(id, title),
          isRuined: isRuined,
        ),
      );
    }

    // Dynamic Mascot Recommendation Text
    final recommendedQuote = isRuined
        ? "Sıradaki Hedef: Harran Külliyesi'ni restore edebilirsin! 🔨 Dokun ve 3D inşayı başlat!"
        : "Bildiğim tek şey, hiçbir şey bilmediğimdir. Felsefe kütüphanene güç verir!";

    // 3. 3D Sokrates Mascot Cutout
    if (unlockedMascots.contains('sokrates')) {
      add(
        MascotFlameComponent(
          mascotId: 'sokrates',
          mascotName: 'Sokrates',
          quote: recommendedQuote,
          avatarColor: const Color(0xFFF59E0B),
          assetPath: 'sokrates_avatar.png',
          sadAssetPath: 'sokrates_3d_sad.png',
          glbPath: 'assets/models/sokrates.glb',
          sadGlbPath: 'assets/models/sokrates_sad.glb',
          isRuined: isRuined,
          customSize: Vector2(220, 220),
          position: isRuined
              ? Vector2(size.x * 0.74, size.y * 0.72)
              : Vector2(size.x * 0.72, size.y * 0.68),
          waypoints: [
            Vector2(size.x * 0.74, size.y * 0.72),
            Vector2(size.x * 0.68, size.y * 0.75),
            Vector2(size.x * 0.78, size.y * 0.70),
          ],
          onTapQuote: onMascotTapped,
        ),
      );
    }

    // 4. 3D İbn-i Sina Mascot Cutout
    if (unlockedMascots.contains('ibn_sina')) {
      add(
        MascotFlameComponent(
          mascotId: 'ibn_sina',
          mascotName: 'İbn-i Sina',
          quote: 'Aletlerin en faydalısı kalemdir. Tıp ve şifa kütüphanene hız katar!',
          avatarColor: const Color(0xFF10B981),
          assetPath: 'ibn_sina_avatar.png',
          sadAssetPath: 'ibn_sina_3d_sad.png',
          glbPath: 'assets/models/ibn_sina.glb',
          sadGlbPath: 'assets/models/ibn_sina_sad.glb',
          isRuined: isRuined,
          position: isRuined
              ? Vector2(size.x * 0.74, size.y * 0.65)
              : Vector2(size.x * 0.68, size.y * 0.58),
          waypoints: [
            Vector2(size.x * 0.68, size.y * 0.58),
            Vector2(size.x * 0.35, size.y * 0.70),
            Vector2(size.x * 0.22, size.y * 0.42),
          ],
          onTapQuote: onMascotTapped,
        ),
      );
    }

    // 5. 3D Einstein Mascot Cutout
    if (unlockedMascots.contains('einstein')) {
      add(
        MascotFlameComponent(
          mascotId: 'einstein',
          mascotName: 'Einstein',
          quote: 'Hayal gücü bilgiden daha önemlidir. Fizik ve uzay zihnini açar!',
          avatarColor: const Color(0xFF8B5CF6),
          assetPath: 'einstein_avatar.png',
          sadAssetPath: 'einstein_3d_sad.png',
          glbPath: 'assets/models/einstein.glb',
          sadGlbPath: 'assets/models/einstein_sad.glb',
          isRuined: isRuined,
          position: isRuined
              ? Vector2(size.x * 0.50, size.y * 0.60)
              : Vector2(size.x * 0.50, size.y * 0.38),
          waypoints: [
            Vector2(size.x * 0.50, size.y * 0.38),
            Vector2(size.x * 0.78, size.y * 0.36),
            Vector2(size.x * 0.58, size.y * 0.58),
          ],
          onTapQuote: onMascotTapped,
        ),
      );
    }
  }
}
