import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lugat/core/constants/app_colors.dart';
import 'package:lugat/features/isometric_map/domain/models/ancient_garden_models.dart';
import 'package:lugat/features/isometric_map/presentation/widgets/building_detail_modal.dart';
import 'package:lugat/features/isometric_map/presentation/widgets/garden_shop_modal.dart';
import 'package:lugat/features/isometric_map/presentation/widgets/offline_welcome_dialog.dart';
import 'package:lugat/features/isometric_map/presentation/widgets/revival_ritual_dialog.dart';
import 'package:lugat/features/isometric_map/providers/ancient_garden_provider.dart';
import 'package:lugat/features/word_wheel/models/word_puzzle_model.dart';
import 'package:lugat/features/word_wheel/presentation/widgets/auxiliary_word_modal.dart';
import 'package:lugat/features/word_wheel/presentation/widgets/sentence_board_widget.dart';
import 'package:lugat/features/word_wheel/presentation/widgets/word_search_grid_widget.dart';
import 'package:lugat/features/word_wheel/providers/word_wheel_provider.dart';
import 'package:lugat/features/daily_streak/providers/daily_streak_provider.dart';
import 'package:lugat/features/daily_streak/presentation/widgets/daily_streak_modal.dart';
import 'package:lugat/features/daily_streak/presentation/widgets/daily_streak_celebration_dialog.dart';

class FlyingBoostParticle {
  Offset position;
  Offset velocity;
  Color color;
  double life;
  final double maxLife;
  final double size;
  final String? text;

  FlyingBoostParticle({
    required this.position,
    required this.velocity,
    required this.color,
    this.life = 1.0,
    double? maxLife,
    this.size = 4.0,
    this.text,
  }) : maxLife = maxLife ?? life;

  bool get isDead => life <= 0;

  void update(double dt) {
    life -= dt;
    position += velocity * dt;
    if (text != null) {
      velocity = Offset(velocity.dx, velocity.dy - 20.0 * dt);
    }
  }
}

class AncientSettlementScreen extends ConsumerStatefulWidget {
  const AncientSettlementScreen({super.key});

  @override
  ConsumerState<AncientSettlementScreen> createState() =>
      _AncientSettlementScreenState();
}

class _AncientSettlementScreenState
    extends ConsumerState<AncientSettlementScreen>
    with SingleTickerProviderStateMixin {
  // Interactive Camera Controller
  Offset _cameraOffset = const Offset(0, -160);
  double _zoom = 1.0;
  double _baseScale = 1.0;

  // Animation & Particle ticker
  late final Ticker _ticker;
  double _globalTime = 0.0;
  Duration _lastElapsed = Duration.zero;
  final List<FlyingBoostParticle> _particles = [];
  int _lastWordBoostTrigger = 0;

  @override
  void initState() {
    super.initState();

    _ticker = createTicker((elapsed) {
      if (_lastElapsed != Duration.zero) {
        final dt = (elapsed - _lastElapsed).inMicroseconds / 1000000.0;
        _globalTime += dt;

        // Update particles
        for (int i = _particles.length - 1; i >= 0; i--) {
          final p = _particles[i];
          p.update(dt);
          if (p.isDead) {
            _particles.removeAt(i);
          }
        }
        if (mounted) setState(() {});
      }
      _lastElapsed = elapsed;
    })..start();

    // Check for offline modal on start
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (ref.read(ancientGardenProvider).showOfflineModal) {
        _showOfflineWelcomeDialog();
      }
    });
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  void _spawnBoostParticles({bool isCritical = false}) {
    final rng = Random();
    final count = isCritical ? 24 : 12;
    for (int i = 0; i < count; i++) {
      _particles.add(
        FlyingBoostParticle(
          position: Offset(
            (rng.nextDouble() - 0.5) * 120,
            (rng.nextDouble() - 0.5) * 60 + 160,
          ),
          velocity: Offset(
            (rng.nextDouble() - 0.5) * 80,
            -rng.nextDouble() * 90 - 40,
          ),
          color: isCritical ? AppColors.warmOchre : AppColors.cyanAccent,
          life: 1.2 + rng.nextDouble() * 0.6,
          size: isCritical ? 5.0 : 3.5,
          text: i == 0 ? (isCritical ? '⚡ KRİTİK HIZ!' : '+1 HIZ') : null,
        ),
      );
    }
  }

  bool _isCompletionDialogShowing = false;

  void _showExitConfirmationDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF0F172A),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
        ),
        title: const Row(
          children: [
            Text('🚪', style: TextStyle(fontSize: 24)),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Oyundan Çıkılsın mı?',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Bulmaca ve Kadim Bahçe ilerlemeniz otomatik olarak kaydedildi. Ana sayfaya dönmek istediğinize emin misiniz?',
              style: TextStyle(
                color: Colors.white70,
                fontSize: 14,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFF1E293B),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                    color: AppColors.emeraldGreen.withValues(alpha: 0.3)),
              ),
              child: const Row(
                children: [
                  Icon(Icons.check_circle_outline,
                      color: AppColors.emeraldGreen, size: 20),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'İlerlemeniz korundu, dilediğiniz zaman kaldığınız yerden devam edebilirsiniz.',
                      style: TextStyle(color: Colors.white60, fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actionsPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text(
              'Devam Et',
              style:
                  TextStyle(color: Colors.white70, fontWeight: FontWeight.w600),
            ),
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent.shade700,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            ),
            onPressed: () {
              Navigator.of(ctx).pop();
              ref.read(wordWheelProvider.notifier).openCategorySelector();
              if (Navigator.of(context).canPop()) {
                Navigator.of(context).pop();
              }
            },
            icon: const Icon(Icons.exit_to_app, size: 18),
            label: const Text(
              'Çıkış Yap',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  void _showCompletionDialog(BuildContext context, WidgetRef ref,
      WordPuzzleLevel level, WordWheelState state) {
    if (_isCompletionDialogShowing) return;
    _isCompletionDialogShowing = true;

    // Extend daily streak on puzzle completion
    ref.read(dailyStreakProvider.notifier).recordPuzzleSolved().then((extended) {
      if (extended && context.mounted) {
        final streak = ref.read(dailyStreakProvider).currentStreak;
        DailyStreakCelebrationDialog.show(context, streak);
      }
    });

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        backgroundColor: AppColors.emeraldGreen,
        content: Padding(
          padding: const EdgeInsets.all(8.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.stars, color: Colors.amber, size: 56),
              const SizedBox(height: 12),
              const Text(
                "Tebrikler! Seviye Tamamlandı 🎉",
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                level.knowledge.title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.amberAccent,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                level.knowledge.description,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  color: Colors.white70,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    Column(
                      children: [
                        const Icon(Icons.timer_outlined,
                            color: Colors.white70, size: 20),
                        const SizedBox(height: 4),
                        Text(
                          state.formattedTime,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    Column(
                      children: [
                        Container(
                          width: 22,
                          height: 22,
                          decoration: BoxDecoration(
                            color: Colors.amber.withValues(alpha: 0.2),
                            shape: BoxShape.circle,
                            border:
                                Border.all(color: Colors.amber, width: 1.2),
                          ),
                          alignment: Alignment.center,
                          child: const Text('₺',
                              style: TextStyle(
                                  color: Colors.amber,
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  height: 1.0)),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          "+₺${level.knowledge.rewardCoins}",
                          style: const TextStyle(
                            color: Colors.amber,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    Column(
                      children: [
                        const Icon(Icons.diamond_outlined,
                            color: Colors.cyanAccent, size: 20),
                        const SizedBox(height: 4),
                        Text(
                          "+${level.knowledge.rewardGems} Elmas",
                          style: const TextStyle(
                            color: Colors.cyanAccent,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: const BorderSide(color: Colors.white70),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: () {
                            _isCompletionDialogShowing = false;
                            Navigator.of(ctx).pop();
                            ref.read(wordWheelProvider.notifier).replayLevel();
                          },
                          icon: const Icon(Icons.replay, size: 18),
                          label: const Text("Tekrar Oyna"),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: AppColors.emeraldGreen,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: () {
                            _isCompletionDialogShowing = false;
                            Navigator.of(ctx).pop();
                            ref.read(wordWheelProvider.notifier).nextLevel();
                          },
                          icon: const Icon(Icons.arrow_forward, size: 18),
                          label: const Text(
                            "Sonraki",
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextButton.icon(
                    onPressed: () {
                      _isCompletionDialogShowing = false;
                      Navigator.of(ctx).pop();
                      ref
                          .read(wordWheelProvider.notifier)
                          .openCategorySelector();
                      if (Navigator.of(context).canPop()) {
                        Navigator.of(context).pop();
                      }
                    },
                    icon: const Icon(Icons.grid_view_rounded,
                        color: Colors.white70, size: 18),
                    label: const Text("Kategori Destesine Dön ↩️",
                        style: TextStyle(
                            color: Colors.white70,
                            fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ).then((_) {
      _isCompletionDialogShowing = false;
    });
  }

  void _showItemDetailModal(String chunkKey, String itemId) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => BuildingDetailModal(chunkKey: chunkKey, itemId: itemId),
    );
  }

  void _showChunkUnlockDialog(MapChunk chunk) {
    final canUnlock = ref
        .read(ancientGardenProvider.notifier)
        .canUnlockChunk(chunk.chunkX, chunk.chunkY);
    final state = ref.read(ancientGardenProvider);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF0F172A),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Row(
          children: [
            const Text('🗺️', style: TextStyle(fontSize: 22)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                '${chunk.title} Kilidini Aç',
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Bu 20x20 yeni vadi parselini yerleşkene katarak inşaat alanını genişlet!',
              style: TextStyle(color: Colors.white70, fontSize: 13),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFF1E293B),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Gerekli Altın:',
                          style: TextStyle(color: Colors.white60, fontSize: 13)),
                      Row(
                        children: [
                          const Icon(Icons.monetization_on,
                              color: AppColors.warmOchre, size: 16),
                          const SizedBox(width: 4),
                          Text(
                            '${chunk.unlockCost}',
                            style: TextStyle(
                              color: state.coins >= chunk.unlockCost
                                  ? AppColors.warmOchre
                                  : Colors.redAccent,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Çözülen Bulmaca:',
                          style: TextStyle(color: Colors.white60, fontSize: 13)),
                      Text(
                        '${state.totalPuzzlesSolved} / ${chunk.requiredPuzzleCount}',
                        style: TextStyle(
                          color: state.totalPuzzlesSolved >=
                                  chunk.requiredPuzzleCount
                              ? AppColors.emeraldGreen
                              : Colors.redAccent,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Vazgeç', style: TextStyle(color: Colors.white54)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor:
                  canUnlock ? AppColors.emeraldGreen : Colors.grey.shade800,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: canUnlock
                ? () {
                    ref
                        .read(ancientGardenProvider.notifier)
                        .unlockChunk(chunk.chunkX, chunk.chunkY);
                    Navigator.of(ctx).pop();
                  }
                : null,
            child: const Text('Parseli Aç ✨'),
          ),
        ],
      ),
    );
  }

  void _showOfflineWelcomeDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => const OfflineWelcomeDialog(),
    );
  }

  void _showShopModal() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => GardenShopModal(
        onItemSelected: (item) {
          ref.read(ancientGardenProvider.notifier).startPlacement(item);
        },
      ),
    );
  }

  void _showRevivalRitualDialog() {
    showDialog(
      context: context,
      builder: (ctx) => const RevivalRitualDialog(),
    );
  }

  void _onWordSolved(bool isCritical) {
    ref
        .read(ancientGardenProvider.notifier)
        .applyWordSolvedBoost(isCritical: isCritical);
    _spawnBoostParticles(isCritical: isCritical);
  }

  void _spawnHarvestParticles(Offset pos, int coins, int seeds) {
    final rng = Random();
    // Floating coin/seed text label
    _particles.add(
      FlyingBoostParticle(
        position: pos + const Offset(0, -12),
        velocity: const Offset(0, -45),
        color: const Color(0xFFFDE047),
        life: 1.2,
        size: 4.8,
        text: '+$coins 💰  +$seeds 🌱',
      ),
    );

    // Sparkle stars
    for (int i = 0; i < 6; i++) {
      _particles.add(
        FlyingBoostParticle(
          position: pos + Offset((rng.nextDouble() - 0.5) * 16, (rng.nextDouble() - 0.5) * 10),
          velocity: Offset((rng.nextDouble() - 0.5) * 60, -rng.nextDouble() * 50 - 20),
          color: i % 2 == 0 ? const Color(0xFFF59E0B) : const Color(0xFF10B981),
          life: 0.8 + rng.nextDouble() * 0.4,
          size: 3.2,
        ),
      );
    }
  }

  void _handleTap(Offset localPos, Size size) {
    final gardenState = ref.read(ancientGardenProvider);

    // Invert camera transform to find world isometric coordinates
    final relX = (localPos.dx - (size.width / 2 + _cameraOffset.dx)) / _zoom;
    final relY = (localPos.dy - (size.height / 2 + _cameraOffset.dy)) / _zoom;

    // Inverse isometric projection: (x - y)*32 = relX, (x + y)*16 = relY
    final totalGx = (relX / 32.0 + relY / 16.0) / 2.0;
    final totalGy = (relY / 16.0 - relX / 32.0) / 2.0;

    final chunkX = (totalGx / 20.0).floor();
    final chunkY = (totalGy / 20.0).floor();
    final localGx = (totalGx - chunkX * 20.0).floor();
    final localGy = (totalGy - chunkY * 20.0).floor();

    final chunkKey = '$chunkX,$chunkY';

    // Placement Mode Hover / Position Update
    if (gardenState.isPlacementMode) {
      if (chunkKey == gardenState.selectedChunkKey &&
          localGx >= 0 &&
          localGx < 20 &&
          localGy >= 0 &&
          localGy < 20) {
        ref
            .read(ancientGardenProvider.notifier)
            .updatePlacementCoord(localGx, localGy);
      }
      return;
    }

    // Multi-Road Placement Mode (Draw road path on grid)
    if (gardenState.isMultiRoadMode) {
      if (chunkKey == gardenState.selectedChunkKey &&
          localGx >= 0 &&
          localGx < 20 &&
          localGy >= 0 &&
          localGy < 20) {
        ref
            .read(ancientGardenProvider.notifier)
            .toggleMultiRoadPoint(localGx, localGy);
      }
      return;
    }

    final chunks = gardenState.chunks;
    final clickedChunk = chunks[chunkKey];

    if (clickedChunk != null) {
      if (!clickedChunk.isUnlocked) {
        _showChunkUnlockDialog(clickedChunk);
        return;
      }

      // Check for item click on unlocked chunk
      if (localGx >= 0 && localGx < 20 && localGy >= 0 && localGy < 20) {
        for (final item in clickedChunk.placedItems) {
          if (localGx >= item.localGridX &&
              localGx < item.localGridX + item.sizeX &&
              localGy >= item.localGridY &&
              localGy < item.localGridY + item.sizeY) {
            // Lumber Inc Juicy Tap: bounce and collect bonus floating resource
            final tapReward = ref.read(ancientGardenProvider.notifier).tapItem(chunkKey, item.id);
            if (tapReward != null) {
              final gx = clickedChunk.chunkX * 20.0 + item.localGridX + item.sizeX * 0.5;
              final gy = clickedChunk.chunkY * 20.0 + item.localGridY + item.sizeY * 0.5;
              final screenPos = Offset(
                (gx - gy) * 32.0,
                (gx + gy) * 16.0,
              );
              _spawnHarvestParticles(screenPos, tapReward['coins'] ?? 5, tapReward['seeds'] ?? 1);
            }
            ref.read(ancientGardenProvider.notifier).selectItem(item.id);
            _showItemDetailModal(chunkKey, item.id);
            return;
          }
        }
        ref.read(ancientGardenProvider.notifier).selectChunk(chunkKey);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final gardenState = ref.watch(ancientGardenProvider);
    final wordWheelState = ref.watch(wordWheelProvider);
    final wordWheelNotifier = ref.read(wordWheelProvider.notifier);

    // Boost particles trigger
    if (gardenState.wordSolveBoostTrigger != _lastWordBoostTrigger) {
      _lastWordBoostTrigger = gardenState.wordSolveBoostTrigger;
      _spawnBoostParticles(isCritical: gardenState.isFrenzyActive);
    }

    final isFullScreen = gardenState.isFullScreen3D;

    // Level completion dialog trigger
    if (wordWheelState.showCompletionPopup &&
        !_isCompletionDialogShowing &&
        wordWheelState.currentLevel != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _showCompletionDialog(
            context, ref, wordWheelState.currentLevel!, wordWheelState);
      });
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        _showExitConfirmationDialog();
      },
      child: Scaffold(
        backgroundColor: const Color(0xFF2E5A36), // Vibrant base meadow background
        body: SafeArea(
          child: Column(
            children: [
              // 🌿 3D WORLD MAP VIEWPORT
              Expanded(
                flex: isFullScreen ? 10 : 6,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final size = constraints.biggest;
                          return GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onScaleStart: (details) {
                              _baseScale = _zoom;
                            },
                            onScaleUpdate: (details) {
                              setState(() {
                                if (details.scale != 1.0) {
                                  _zoom = (_baseScale * details.scale)
                                      .clamp(0.6, 2.0);
                                } else {
                                  _cameraOffset += details.focalPointDelta;
                                }
                              });
                            },
                            onTapUp: (details) {
                              _handleTap(details.localPosition, size);
                            },
                            child: CustomPaint(
                              size: Size.infinite,
                              painter: WorldMapPainter(
                                cameraOffset: _cameraOffset,
                                zoom: _zoom,
                                globalTime: _globalTime,
                                chunks: gardenState.chunks,
                                selectedChunkKey: gardenState.selectedChunkKey,
                                selectedItemId: gardenState.selectedItemId,
                                isPlacementMode: gardenState.isPlacementMode,
                                placementItem: gardenState.placementItem,
                                placementGridX: gardenState.placementGridX,
                                placementGridY: gardenState.placementGridY,
                                canPlace: ref
                                    .read(ancientGardenProvider.notifier)
                                    .canPlaceAtCurrentCoord(),
                                isFrenzy: gardenState.isFrenzyActive,
                                workers: gardenState.workers,
                                transportCarts: gardenState.transportCarts,
                                isMultiRoadMode: gardenState.isMultiRoadMode,
                                multiRoadSelectedPoints: gardenState.multiRoadSelectedPoints,
                                particles: _particles,
                              ),
                            ),
                          );
                        },
                      ),
                    ),

                    // Top HUD Overlay
                    Positioned(
                      top: 10,
                      left: 10,
                      right: 10,
                      child: _buildTopHUD(gardenState),
                    ),

                    // Single Placement Mode Controls
                    if (gardenState.isPlacementMode)
                      Positioned(
                        bottom: 12,
                        left: 16,
                        right: 16,
                        child: _buildPlacementControls(gardenState),
                      ),

                    // Multi-Road Placement Mode Controls
                    if (gardenState.isMultiRoadMode)
                      Positioned(
                        bottom: 12,
                        left: 16,
                        right: 16,
                        child: _buildMultiRoadControls(gardenState),
                      ),

                    // Floating Quick Actions
                    if (!gardenState.isPlacementMode && !gardenState.isMultiRoadMode)
                      Positioned(
                        bottom: 12,
                        right: 12,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _buildCircleActionButton(
                              icon: Icons.storefront,
                              color: AppColors.warmOchre,
                              tooltip: 'Çarşı & Fidanlık',
                              onTap: _showShopModal,
                            ),
                            const SizedBox(height: 8),
                            _buildCircleActionButton(
                              icon: Icons.water_drop,
                              color: AppColors.cyanAccent,
                              tooltip: 'Canlandırma Ritüeli',
                              onTap: _showRevivalRitualDialog,
                            ),
                            const SizedBox(height: 8),
                            _buildCircleActionButton(
                              icon: Icons.my_location,
                              color: AppColors.emeraldGreen,
                              tooltip: 'Merkeze Odaklan',
                              onTap: () {
                                setState(() {
                                  _cameraOffset = const Offset(0, -160);
                                  _zoom = 1.0;
                                });
                              },
                            ),
                            const SizedBox(height: 8),
                            _buildCircleActionButton(
                              icon: isFullScreen
                                  ? Icons.fullscreen_exit
                                  : Icons.fullscreen,
                              color: Colors.white,
                              tooltip:
                                  isFullScreen ? 'Bölünmüş Ekran' : 'Tam Ekran 3D',
                              onTap: () {
                                ref
                                    .read(ancientGardenProvider.notifier)
                                    .toggleFullScreen3D();
                              },
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),

              // 📜 BOTTOM WORD WHEEL / PUZZLE SECTION
              if (!isFullScreen)
                Expanded(
                  flex: 4,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: const BoxDecoration(
                      color: Color(0xFF0F172A),
                      borderRadius:
                          BorderRadius.vertical(top: Radius.circular(24)),
                      boxShadow: [
                        BoxShadow(
                            color: Colors.black54,
                            blurRadius: 12,
                            offset: Offset(0, -4)),
                      ],
                    ),
                    child: _buildBottomPuzzleSection(
                        wordWheelState, wordWheelNotifier),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopHUD(AncientGardenState state) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A).withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white12),
        boxShadow: const [
          BoxShadow(color: Colors.black38, blurRadius: 8, offset: Offset(0, 2)),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Left: Back button & Resources
          Row(
            children: [
              IconButton(
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                icon: const Icon(Icons.arrow_back_ios_new_rounded,
                    color: Colors.white70, size: 20),
                tooltip: "Oyundan Çıkış",
                onPressed: _showExitConfirmationDialog,
              ),
              const SizedBox(width: 10),

              // Coins (₺)
              Row(
                children: [
                  Container(
                    width: 18,
                    height: 18,
                    decoration: BoxDecoration(
                      color: AppColors.warmOchre.withValues(alpha: 0.2),
                      shape: BoxShape.circle,
                      border:
                          Border.all(color: AppColors.warmOchre, width: 1.2),
                    ),
                    alignment: Alignment.center,
                    child: const Text('₺',
                        style: TextStyle(
                            color: AppColors.warmOchre,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            height: 1.0)),
                  ),
                  const SizedBox(width: 5),
                  Text(
                    '${state.coins}',
                    style: const TextStyle(
                        color: AppColors.warmOchre,
                        fontWeight: FontWeight.bold,
                        fontSize: 13),
                  ),
                ],
              ),

              const SizedBox(width: 10),

              // Seeds
              Row(
                children: [
                  const Icon(Icons.eco, color: AppColors.emeraldGreen, size: 18),
                  const SizedBox(width: 4),
                  Text(
                    '${state.seeds}',
                    style: const TextStyle(
                        color: AppColors.emeraldGreen,
                        fontWeight: FontWeight.bold,
                        fontSize: 13),
                  ),
                ],
              ),
              const SizedBox(width: 10),

              // Workers
              Row(
                children: [
                  const Icon(Icons.handyman, color: Colors.amber, size: 16),
                  const SizedBox(width: 4),
                  Text(
                    '${state.idleWorkersCount}/${state.maxWorkers}',
                    style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 12),
                  ),
                ],
              ),
            ],
          ),

          // Right: Streak, Passive Income & Frenzy
          Row(
            children: [
              // 🔥 Flame Streak Badge Button
              InkWell(
                onTap: () => DailyStreakModal.show(context),
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  margin: const EdgeInsets.only(right: 6),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEA580C).withValues(alpha: 0.25),
                    borderRadius: BorderRadius.circular(10),
                    border:
                        Border.all(color: const Color(0xFFF97316), width: 1.2),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('🔥', style: TextStyle(fontSize: 13)),
                      const SizedBox(width: 3),
                      Text(
                        '${ref.watch(dailyStreakProvider).currentStreak}',
                        style: const TextStyle(
                          color: Color(0xFFFDE047),
                          fontWeight: FontWeight.w900,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (state.isFrenzyActive)
                Container(
                  margin: const EdgeInsets.only(right: 6),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.warmOchre.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.warmOchre),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.bolt,
                          color: AppColors.warmOchre, size: 14),
                      const SizedBox(width: 2),
                      Text(
                        '${state.frenzyRemainingSeconds ~/ 60}d',
                        style: const TextStyle(
                            color: AppColors.warmOchre,
                            fontWeight: FontWeight.bold,
                            fontSize: 11),
                      ),
                    ],
                  ),
                ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.white10,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.trending_up,
                        color: AppColors.cyanAccent, size: 14),
                    const SizedBox(width: 4),
                    Text(
                      '+${state.totalPassiveCoinsPerHour}/s',
                      style: const TextStyle(
                          color: AppColors.cyanAccent,
                          fontWeight: FontWeight.bold,
                          fontSize: 11),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCircleActionButton({
    required IconData icon,
    required Color color,
    required String tooltip,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: const Color(0xFF0F172A).withValues(alpha: 0.85),
            shape: BoxShape.circle,
            border: Border.all(color: color.withValues(alpha: 0.7), width: 1.5),
            boxShadow: [
              BoxShadow(
                color: color.withValues(alpha: 0.25),
                blurRadius: 10,
                spreadRadius: 1,
              ),
              const BoxShadow(
                color: Colors.black45,
                blurRadius: 6,
                offset: Offset(0, 3),
              ),
            ],
          ),
          child: Icon(icon, color: color, size: 22),
        ),
      ),
    );
  }

  Widget _buildPlacementControls(AncientGardenState state) {
    final notifier = ref.read(ancientGardenProvider.notifier);
    final canPlace = notifier.canPlaceAtCurrentCoord();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A).withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.emeraldGreen.withValues(alpha: 0.6)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // D-Pad Directional Controls
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.arrow_back, color: Colors.white),
                onPressed: () => notifier.updatePlacementCoord(
                    state.placementGridX - 1, state.placementGridY),
              ),
              IconButton(
                icon: const Icon(Icons.arrow_upward, color: Colors.white),
                onPressed: () => notifier.updatePlacementCoord(
                    state.placementGridX, state.placementGridY - 1),
              ),
              IconButton(
                icon: const Icon(Icons.arrow_downward, color: Colors.white),
                onPressed: () => notifier.updatePlacementCoord(
                    state.placementGridX, state.placementGridY + 1),
              ),
              IconButton(
                icon: const Icon(Icons.arrow_forward, color: Colors.white),
                onPressed: () => notifier.updatePlacementCoord(
                    state.placementGridX + 1, state.placementGridY),
              ),
            ],
          ),

          // Confirm & Cancel Actions
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.close, color: Colors.redAccent),
                onPressed: () => notifier.cancelPlacement(),
              ),
              const SizedBox(width: 4),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: canPlace
                      ? AppColors.emeraldGreen
                      : Colors.grey.shade800,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                ),
                icon: const Icon(Icons.check, size: 18),
                label: const Text('İnşa Et',
                    style:
                        TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                onPressed: canPlace
                    ? () {
                        if (notifier.confirmPlacement()) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('İşçi şantiyeye atandı! 👷'),
                              duration: Duration(seconds: 1),
                              backgroundColor: AppColors.emeraldGreen,
                            ),
                          );
                        }
                      }
                    : null,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMultiRoadControls(AncientGardenState state) {
    final notifier = ref.read(ancientGardenProvider.notifier);
    final count = state.multiRoadSelectedPoints.length;
    final total = state.multiRoadTotalCount;
    final canBuild = count > 0;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A).withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.warmOchre.withValues(alpha: 0.8), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: AppColors.warmOchre.withValues(alpha: 0.25),
            blurRadius: 14,
            spreadRadius: 1,
          ),
          const BoxShadow(color: Colors.black54, blurRadius: 8, offset: Offset(0, 4)),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Quota & Instruction
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text('🛣️', style: TextStyle(fontSize: 16)),
                    const SizedBox(width: 6),
                    Text(
                      'Yol Hattı: $count / $total Adet',
                      style: const TextStyle(
                        color: AppColors.warmOchre,
                        fontSize: 13.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                const Text(
                  'Karelere dokunarak kesintisiz yol çizin.',
                  style: TextStyle(color: Colors.white60, fontSize: 10.5),
                ),
              ],
            ),
          ),

          // Cancel & Confirm Buttons
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: const Icon(Icons.close, color: Colors.redAccent, size: 22),
                tooltip: 'İptal',
                onPressed: () => notifier.cancelMultiRoadPlacement(),
              ),
              const SizedBox(width: 4),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: canBuild ? AppColors.emeraldGreen : Colors.grey.shade800,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  elevation: canBuild ? 4 : 0,
                ),
                icon: const Icon(Icons.check, size: 18),
                label: Text(
                  'İnşa Et ($count)',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                ),
                onPressed: canBuild
                    ? () {
                        if (notifier.confirmMultiRoadPlacement()) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('🛣️ $count parça antik yol başarıyla döşendi! ✨'),
                              backgroundColor: AppColors.emeraldGreen,
                            ),
                          );
                        }
                      }
                    : null,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBottomPuzzleSection(
    WordWheelState wordWheelState,
    WordWheelNotifier wordWheelNotifier,
  ) {
    if (wordWheelState.isLoading) {
      return const Center(
          child: CircularProgressIndicator(color: AppColors.emeraldGreen));
    }

    final level = wordWheelState.currentLevel;
    if (level == null) {
      return const Center(
          child: Text('Bulmaca yüklenemedi',
              style: TextStyle(color: Colors.white70)));
    }

    return Column(
      children: [
        if (wordWheelState.isLevelCompleted)
          Container(
            margin: const EdgeInsets.only(bottom: 6),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.emeraldGreen.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.emeraldGreen, width: 1),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Row(
                  children: [
                    Icon(Icons.check_circle_rounded, color: AppColors.emeraldGreen, size: 16),
                    SizedBox(width: 6),
                    Text(
                      "Seviye Tamamlandı!",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                GestureDetector(
                  onTap: () => wordWheelNotifier.resetCurrentLevel(),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppColors.emeraldGreen,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.replay_rounded, color: Colors.white, size: 14),
                        SizedBox(width: 4),
                        Text(
                          "Tekrar Çöz",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        SentenceBoardWidget(
          sentenceWords: level.sentenceWords,
          solvedWordIds: wordWheelState.solvedWordIds,
          flyingWord: wordWheelState.flyingWord,
          flyingTargetId: wordWheelState.flyingWordTargetId,
          onTapAuxiliary: (word) {
            showModalBottomSheet(
              context: context,
              isScrollControlled: true,
              backgroundColor: Colors.transparent,
              builder: (ctx) => AuxiliaryWordModal(
                word: word,
                onGuessSubmitted: (guess) {
                  final isCorrect =
                      wordWheelNotifier.submitAuxiliaryWordGuess(word.id, guess);
                  if (isCorrect) {
                    _onWordSolved(true);
                  }
                  return isCorrect;
                },
                onClose: () => Navigator.of(ctx).pop(),
              ),
            );
          },
        ),
        const SizedBox(height: 6),
        Expanded(
          child: WordSearchGridWidget(
            gridMatrix: wordWheelState.gridMatrix,
            selectedCells: wordWheelState.selectedGridCells,
            hintCells: wordWheelState.hintGridCells,
            currentSelectedWord: wordWheelState.currentSelectedWord,
            onSelectionPathChanged: (cells) {
              wordWheelNotifier.setGridSelectionPath(cells);
            },
            onSelectionEnd: () {
              final selectedWord = wordWheelState.currentSelectedWord;
              final isFound = wordWheelNotifier.endGridSelection();
              if (isFound) {
                final isCritical = selectedWord.length >= 6;
                _onWordSolved(isCritical);
              }
            },
          ),
        ),
      ],
    );
  }
}

/// 🏛️ PURE HIGH-PERFORMANCE ISOMETRIC WORLD MAP PAINTER
class WorldMapPainter extends CustomPainter {
  final Offset cameraOffset;
  final double zoom;
  final double globalTime;
  final Map<String, MapChunk> chunks;
  final String selectedChunkKey;
  final String? selectedItemId;
  final bool isPlacementMode;
  final GardenCatalogItem? placementItem;
  final int placementGridX;
  final int placementGridY;
  final bool canPlace;
  final bool isFrenzy;
  final List<WorkerEntity> workers;
  final List<TransportCartEntity> transportCarts;
  final bool isMultiRoadMode;
  final List<Point<int>> multiRoadSelectedPoints;
  final List<FlyingBoostParticle> particles;

  WorldMapPainter({
    required this.cameraOffset,
    required this.zoom,
    required this.globalTime,
    required this.chunks,
    required this.selectedChunkKey,
    required this.selectedItemId,
    required this.isPlacementMode,
    required this.placementItem,
    required this.placementGridX,
    required this.placementGridY,
    required this.canPlace,
    required this.isFrenzy,
    required this.workers,
    required this.transportCarts,
    this.isMultiRoadMode = false,
    this.multiRoadSelectedPoints = const [],
    required this.particles,
  });

  // Isometric Transformation
  double toScreenX(double x, double y) => (x - y) * 32.0;
  double toScreenY(double x, double y) => (x + y) * 16.0;

  @override
  void paint(Canvas canvas, Size size) {
    // -------------------------------------------------------------
    // ADIM A: TÜM EKRANI KAPLAYAN TABAN ZEMİN (Asla siyah boşluk kalmasın)
    // -------------------------------------------------------------
    final bgPaint = Paint()..color = const Color(0xFF2E5A36); // Canlı vadi çimeni
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), bgPaint);

    // -------------------------------------------------------------
    // ADIM B: KAMERA TRANSFORMASYONU
    // -------------------------------------------------------------
    canvas.save();
    canvas.translate(
      size.width / 2 + cameraOffset.dx,
      size.height / 2 + cameraOffset.dy,
    );
    canvas.scale(zoom);

    // -------------------------------------------------------------
    // ADIM C: İZOMETRİK PROJEKSİYONLA PARSELLERİ VE YOLLARI ÇİZ
    // -------------------------------------------------------------
    // Render all chunks (pristine lush green base without hardcoded roads)
    for (final chunk in chunks.values) {
      _renderChunkBase(canvas, chunk);
    }

    // -------------------------------------------------------------
    // ADIM D: DERİNLİK SIRALAMASI (Y-Sort) İLE BİNA VE AĞAÇLARI ÇİZ
    // -------------------------------------------------------------
    final renderables = <_RenderableEntity>[];

    // 1. Placed Items
    for (final chunk in chunks.values) {
      if (chunk.isUnlocked) {
        for (final item in chunk.placedItems) {
          final gx = chunk.chunkX * 20.0 + item.localGridX + item.sizeX * 0.5;
          final gy = chunk.chunkY * 20.0 + item.localGridY + item.sizeY * 0.5;
          renderables.add(
            _RenderableEntity(
              sortY: gx + gy,
              render: (c) => _renderConstructionItem(c, item, chunk.chunkX, chunk.chunkY),
            ),
          );
        }
      }
    }

    // 2. Workers
    for (final worker in workers) {
      final gx = worker.currentChunkX * 20.0 + worker.worldX;
      final gy = worker.currentChunkY * 20.0 + worker.worldY;
      renderables.add(
        _RenderableEntity(
          sortY: gx + gy,
          render: (c) => _renderWorker(c, worker),
        ),
      );
    }

    // 3. Lumber Inc Roadway Transport Carts
    for (final cart in transportCarts) {
      final gx = cart.currentChunkX * 20.0 + cart.currentWorldX;
      final gy = cart.currentChunkY * 20.0 + cart.currentWorldY;
      renderables.add(
        _RenderableEntity(
          sortY: gx + gy,
          render: (c) => _renderTransportCart(c, cart),
        ),
      );
    }

    // 4. Placement Preview
    if (isPlacementMode && placementItem != null) {
      final parts = selectedChunkKey.split(',');
      final cx = int.tryParse(parts[0]) ?? 0;
      final cy = int.tryParse(parts[1]) ?? 0;
      final gx = cx * 20.0 + placementGridX + placementItem!.sizeX * 0.5;
      final gy = cy * 20.0 + placementGridY + placementItem!.sizeY * 0.5;
      renderables.add(
        _RenderableEntity(
          sortY: gx + gy,
          render: (c) => _renderPlacementPreview(c, cx, cy),
        ),
      );
    }

    // Sort by depth (Y-Sort: back to front)
    renderables.sort((a, b) => a.sortY.compareTo(b.sortY));

    for (final entity in renderables) {
      entity.render(canvas);
    }

    // Multi-Road Blueprint Preview (Draws neon sequence path on map)
    if (isMultiRoadMode && multiRoadSelectedPoints.isNotEmpty) {
      final parts = selectedChunkKey.split(',');
      final cx = int.tryParse(parts[0]) ?? 0;
      final cy = int.tryParse(parts[1]) ?? 0;

      for (int i = 0; i < multiRoadSelectedPoints.length; i++) {
        final pt = multiRoadSelectedPoints[i];
        final screenPos = Offset(
          toScreenX(cx * 20.0 + pt.x + 0.5, cy * 20.0 + pt.y + 0.5),
          toScreenY(cx * 20.0 + pt.x + 0.5, cy * 20.0 + pt.y + 0.5),
        );

        final pulse = (sin(globalTime * 6.0 + i * 0.5) + 1.0) * 0.5;

        // Blueprint Iso Diamond
        final diamondPath = Path()
          ..moveTo(screenPos.dx, screenPos.dy - 16)
          ..lineTo(screenPos.dx + 32, screenPos.dy)
          ..lineTo(screenPos.dx, screenPos.dy + 16)
          ..lineTo(screenPos.dx - 32, screenPos.dy)
          ..close();

        canvas.drawPath(
          diamondPath,
          Paint()..color = const Color(0xFF0284C7).withValues(alpha: 0.35 + pulse * 0.2),
        );

        canvas.drawPath(
          diamondPath,
          Paint()
            ..color = const Color(0xFF38BDF8)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.8,
        );

        // Sequence badge
        final tp = TextPainter(
          text: TextSpan(
            text: '${i + 1}',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, screenPos - Offset(tp.width / 2, tp.height / 2));

        // Connect with previous point via golden blueprint dashed line
        if (i > 0) {
          final prevPt = multiRoadSelectedPoints[i - 1];
          final prevPos = Offset(
            toScreenX(cx * 20.0 + prevPt.x + 0.5, cy * 20.0 + prevPt.y + 0.5),
            toScreenY(cx * 20.0 + prevPt.x + 0.5, cy * 20.0 + prevPt.y + 0.5),
          );

          canvas.drawLine(
            prevPos,
            screenPos,
            Paint()
              ..color = AppColors.warmOchre.withValues(alpha: 0.85)
              ..strokeWidth = 2.2
              ..strokeCap = StrokeCap.round,
          );
        }
      }
    }

    // Render Lock Badges on locked chunks
    for (final chunk in chunks.values) {
      if (!chunk.isUnlocked) {
        _renderLockBadge(canvas, chunk);
      }
    }

    // Render Boost Particles
    _renderParticles(canvas);

    // -------------------------------------------------------------
    // ADIM E: RESTORE
    // -------------------------------------------------------------
    canvas.restore();

    // Frenzy Border Glow
    if (isFrenzy) {
      final glowPaint = Paint()
        ..color = AppColors.warmOchre.withValues(
            alpha: (sin(globalTime * 4.0) + 1.0) * 0.15)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6.0;
      canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), glowPaint);
    }
  }

  void _renderChunkBase(Canvas canvas, MapChunk chunk) {
    final cx = chunk.chunkX;
    final cy = chunk.chunkY;

    final p0 = Offset(toScreenX(cx * 20.0, cy * 20.0), toScreenY(cx * 20.0, cy * 20.0));
    final p1 = Offset(toScreenX(cx * 20.0 + 20.0, cy * 20.0), toScreenY(cx * 20.0 + 20.0, cy * 20.0));
    final p2 = Offset(toScreenX(cx * 20.0 + 20.0, cy * 20.0 + 20.0), toScreenY(cx * 20.0 + 20.0, cy * 20.0 + 20.0));
    final p3 = Offset(toScreenX(cx * 20.0, cy * 20.0 + 20.0), toScreenY(cx * 20.0, cy * 20.0 + 20.0));

    final path = Path()
      ..moveTo(p0.dx, p0.dy)
      ..lineTo(p1.dx, p1.dy)
      ..lineTo(p2.dx, p2.dy)
      ..lineTo(p3.dx, p3.dy)
      ..close();

    if (chunk.isUnlocked) {
      // Unlocked parcel: Lush manicured green #3F7846
      final parcelPaint = Paint()..color = const Color(0xFF3F7846);
      canvas.drawPath(path, parcelPaint);
    } else {
      // Locked parcel: Dark transparent shadow #1B3022 on base terrain
      final shadowPaint = Paint()..color = const Color(0x661B3022);
      canvas.drawPath(path, shadowPaint);
    }
  }

  void _renderConstructionItem(Canvas canvas, ConstructionItem item, int cx, int cy) {
    final gx = cx * 20.0 + item.localGridX + item.sizeX * 0.5;
    final gy = cy * 20.0 + item.localGridY + item.sizeY * 0.5;
    final pos = Offset(toScreenX(gx, gy), toScreenY(gx, gy));

    // Selection highlight
    final isSelected = item.id == selectedItemId;
    if (isSelected) {
      final p0 = Offset(toScreenX(cx * 20.0 + item.localGridX, cy * 20.0 + item.localGridY), toScreenY(cx * 20.0 + item.localGridY, cy * 20.0 + item.localGridY));
      final p1 = Offset(toScreenX(cx * 20.0 + item.localGridX + item.sizeX, cy * 20.0 + item.localGridY), toScreenY(cx * 20.0 + item.localGridX + item.sizeX, cy * 20.0 + item.localGridY));
      final p2 = Offset(toScreenX(cx * 20.0 + item.localGridX + item.sizeX, cy * 20.0 + item.localGridY + item.sizeY), toScreenY(cx * 20.0 + item.localGridX + item.sizeX, cy * 20.0 + item.localGridY + item.sizeY));
      final p3 = Offset(toScreenX(cx * 20.0 + item.localGridX, cy * 20.0 + item.localGridY + item.sizeY), toScreenY(cx * 20.0 + item.localGridX, cy * 20.0 + item.localGridY + item.sizeY));

      final footPath = Path()..moveTo(p0.dx, p0.dy)..lineTo(p1.dx, p1.dy)..lineTo(p2.dx, p2.dy)..lineTo(p3.dx, p3.dy)..close();
      canvas.drawPath(footPath, Paint()..color = AppColors.cyanAccent.withValues(alpha: 0.35));
      canvas.drawPath(footPath, Paint()..color = AppColors.cyanAccent..strokeWidth = 2.0..style = PaintingStyle.stroke);
    }

    // Directional 3D Projected Shadow for items (roads don't need tall elevated shadows)
    final isRoad = item.catalogId.contains('path') ||
        item.catalogId.contains('road') ||
        item.catalogId.contains('trail') ||
        item.catalogId == 'marble_plaza';

    if (!isRoad) {
      final heightFactor = item.catalogItem?.category == ItemCategory.plant ? 48.0 : 40.0;
      _drawProjectedShadow(
        canvas,
        basePos: pos + const Offset(0, 2),
        baseWidth: item.sizeX * 30.0,
        baseDepth: item.sizeY * 16.0,
        height: heightFactor,
      );
    }

    // Lumber Inc Juicy Bounce Matrix Transform
    final bounce = item.bounceScale;
    final hasBounce = bounce != 1.0;
    if (hasBounce) {
      canvas.save();
      canvas.translate(pos.dx, pos.dy);
      canvas.scale(bounce, bounce);
      canvas.translate(-pos.dx, -pos.dy);
    }

    // Foliage health color
    Color foliageColor;
    if (item.healthPercentage >= 0.70) {
      foliageColor = const Color(0xFF43A047);
    } else if (item.healthPercentage >= 0.30) {
      foliageColor = const Color(0xFFC0CA33);
    } else {
      foliageColor = const Color(0xFF8D6E63);
    }

    if (item.isConstructing) {
      _renderScaffolding(canvas, pos, item);
      if (hasBounce) canvas.restore();
      return;
    }

    switch (item.catalogId) {
      case 'olive_tree':
        _renderOliveTree(canvas, pos, foliageColor);
        break;
      case 'plane_tree':
        _renderPlaneTree(canvas, pos, foliageColor);
        break;
      case 'date_palm':
        _renderDatePalm(canvas, pos, foliageColor);
        break;
      case 'vineyard':
        _renderVineyard(canvas, pos, foliageColor);
        break;
      case 'scribe_hut':
        _renderScribeHut(canvas, pos, item.healthPercentage);
        break;
      case 'observatory':
        _renderObservatory(canvas, pos, item.healthPercentage);
        break;
      case 'ancient_archive':
        _renderAncientArchive(canvas, pos, item.healthPercentage);
        break;
      case 'holy_pool':
        _renderHolyPool(canvas, pos);
        break;
      case 'marble_pillar':
        _renderMarblePillar(canvas, pos);
        break;
      case 'worker_tent':
        _renderWorkerTent(canvas, pos);
        break;
      case 'cobblestone_path':
      case 'ancient_stone_road':
      case 'terracotta_brick_path':
      case 'dirt_trail':
      case 'road_curved_bend':
      case 'road_t_junction':
      case 'road_crossroad':
      case 'marble_plaza':
        _renderSmartConnectedRoad(canvas, pos, item, cx, cy);
        break;
      case 'grand_fountain':
        _renderGrandFountain(canvas, pos, item.sizeX, item.sizeY, cx, cy, item);
        break;
      default:
        _renderGenericBuilding(canvas, pos, item);
    }

    if (item.healthPercentage < 0.70) {
      _renderWitheringAlert(canvas, pos);
    }

    if (hasBounce) {
      canvas.restore();
    }
  }

  // -------------------------------------------------------------
  // 🌿 BOTANICAL RENDERERS (Trees & Flora)
  // -------------------------------------------------------------

  void _renderOliveTree(Canvas canvas, Offset pos, Color foliageColor) {
    final trunkPaint = Paint()..color = const Color(0xFF4A3B2C);
    final trunkHighlight = Paint()..color = const Color(0xFF6B553F);
    final sway = sin(globalTime * 2.0) * 2.5;

    // Gnarled ancient trunk with buttress roots
    final trunkPath = Path()
      ..moveTo(pos.dx - 7, pos.dy)
      ..lineTo(pos.dx + 7, pos.dy)
      ..lineTo(pos.dx + 4, pos.dy - 16)
      ..lineTo(pos.dx + 5, pos.dy - 32)
      ..lineTo(pos.dx - 2, pos.dy - 32)
      ..lineTo(pos.dx - 4, pos.dy - 16)
      ..close();
    canvas.drawPath(trunkPath, trunkPaint);
    canvas.drawLine(pos + const Offset(1, -2), pos + const Offset(2, -30), trunkHighlight..strokeWidth = 2.0);

    // Multi-tiered organic foliage clusters
    final litLeaves = Paint()..color = foliageColor;
    final shadedLeaves = Paint()..color = Color.lerp(foliageColor, Colors.black, 0.28)!;
    final highlightLeaves = Paint()..color = Color.lerp(foliageColor, Colors.white, 0.2)!;

    canvas.drawOval(Rect.fromCenter(center: Offset(pos.dx + sway - 10, pos.dy - 38), width: 22, height: 18), shadedLeaves);
    canvas.drawOval(Rect.fromCenter(center: Offset(pos.dx + sway + 10, pos.dy - 38), width: 22, height: 18), litLeaves);
    canvas.drawOval(Rect.fromCenter(center: Offset(pos.dx + sway, pos.dy - 48), width: 26, height: 22), litLeaves);
    canvas.drawCircle(Offset(pos.dx + sway - 2, pos.dy - 52), 7, highlightLeaves);

    // Purple/Black Olives
    final olivePaint = Paint()..color = const Color(0xFF1E1B4B);
    canvas.drawCircle(Offset(pos.dx + sway - 6, pos.dy - 34), 1.5, olivePaint);
    canvas.drawCircle(Offset(pos.dx + sway + 7, pos.dy - 35), 1.5, olivePaint);
    canvas.drawCircle(Offset(pos.dx + sway + 1, pos.dy - 42), 1.5, olivePaint);
  }

  void _renderPlaneTree(Canvas canvas, Offset pos, Color foliageColor) {
    final trunkPaint = Paint()..color = const Color(0xFF38291D);
    final trunkLight = Paint()..color = const Color(0xFF5A442E);
    final sway = sin(globalTime * 1.5) * 3.0;

    // Grand Çınar Trunk with wide roots
    final trunkPath = Path()
      ..moveTo(pos.dx - 12, pos.dy)
      ..quadraticBezierTo(pos.dx - 6, pos.dy - 12, pos.dx - 7, pos.dy - 44)
      ..lineTo(pos.dx + 7, pos.dy - 44)
      ..quadraticBezierTo(pos.dx + 6, pos.dy - 12, pos.dx + 12, pos.dy)
      ..close();
    canvas.drawPath(trunkPath, trunkPaint);
    canvas.drawLine(pos + const Offset(2, -2), pos + const Offset(3, -42), trunkLight..strokeWidth = 3.0);

    // Expansive layered foliage
    final litLeaves = Paint()..color = foliageColor;
    final shadedLeaves = Paint()..color = Color.lerp(foliageColor, Colors.black, 0.32)!;
    final topLeaves = Paint()..color = Color.lerp(foliageColor, Colors.yellow, 0.18)!;

    canvas.drawOval(Rect.fromCenter(center: Offset(pos.dx + sway - 16, pos.dy - 52), width: 36, height: 28), shadedLeaves);
    canvas.drawOval(Rect.fromCenter(center: Offset(pos.dx + sway + 16, pos.dy - 52), width: 36, height: 28), litLeaves);
    canvas.drawOval(Rect.fromCenter(center: Offset(pos.dx + sway, pos.dy - 68), width: 44, height: 34), litLeaves);
    canvas.drawOval(Rect.fromCenter(center: Offset(pos.dx + sway, pos.dy - 76), width: 28, height: 20), topLeaves);
  }

  void _renderDatePalm(Canvas canvas, Offset pos, Color foliageColor) {
    final trunkPaint = Paint()..color = const Color(0xFF6E5334);
    final sway = sin(globalTime * 2.2) * 3.0;

    // Curved slender palm trunk with textured rings
    final trunkPath = Path()
      ..moveTo(pos.dx - 5, pos.dy)
      ..quadraticBezierTo(pos.dx + 8, pos.dy - 28, pos.dx + sway, pos.dy - 56)
      ..lineTo(pos.dx + sway + 3, pos.dy - 56)
      ..quadraticBezierTo(pos.dx + 12, pos.dy - 28, pos.dx + 5, pos.dy)
      ..close();
    canvas.drawPath(trunkPath, trunkPaint);

    // Trunk ring notches
    for (int r = 1; r <= 5; r++) {
      final rY = pos.dy - r * 9.0;
      final rX = pos.dx + sin(r * 0.4) * 4.0;
      canvas.drawLine(Offset(rX - 3, rY), Offset(rX + 3, rY), Paint()..color = const Color(0xFF452F19)..strokeWidth = 1.4);
    }

    final top = Offset(pos.dx + sway + 1.5, pos.dy - 56);

    // Golden Date clusters
    final datePaint = Paint()..color = const Color(0xFFF59E0B);
    canvas.drawOval(Rect.fromCenter(center: top + const Offset(-4, 4), width: 6, height: 8), datePaint);
    canvas.drawOval(Rect.fromCenter(center: top + const Offset(4, 4), width: 6, height: 8), datePaint);

    // Arching feathered palm fronds
    final frondPaint = Paint()
      ..color = foliageColor
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final frondLight = Paint()
      ..color = Color.lerp(foliageColor, Colors.white, 0.25)!
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    for (int i = 0; i < 8; i++) {
      final angle = (i / 8) * pi * 2 + sin(globalTime + i) * 0.1;
      final control = top + Offset(cos(angle) * 16, sin(angle) * 10 - 4);
      final frondEnd = top + Offset(cos(angle) * 28, sin(angle) * 18 + 8);

      final p = Path()..moveTo(top.dx, top.dy)..quadraticBezierTo(control.dx, control.dy, frondEnd.dx, frondEnd.dy);
      canvas.drawPath(p, frondPaint);
      canvas.drawPath(p, frondLight);
    }
  }

  void _renderVineyard(Canvas canvas, Offset pos, Color foliageColor) {
    // Pergola Wooden Trellis
    final woodPaint = Paint()..color = const Color(0xFF5C4033)..strokeWidth = 2.5;
    canvas.drawLine(Offset(pos.dx - 20, pos.dy), Offset(pos.dx - 20, pos.dy - 26), woodPaint);
    canvas.drawLine(Offset(pos.dx + 20, pos.dy), Offset(pos.dx + 20, pos.dy - 26), woodPaint);
    canvas.drawLine(Offset(pos.dx - 22, pos.dy - 26), Offset(pos.dx + 22, pos.dy - 26), woodPaint);
    canvas.drawLine(Offset(pos.dx - 22, pos.dy - 16), Offset(pos.dx + 22, pos.dy - 16), woodPaint..strokeWidth = 1.5);

    // Vine leaves cluster
    final vinePaint = Paint()..color = foliageColor;
    final vineDark = Paint()..color = Color.lerp(foliageColor, Colors.black, 0.3)!;
    canvas.drawCircle(Offset(pos.dx - 10, pos.dy - 24), 9, vineDark);
    canvas.drawCircle(Offset(pos.dx + 10, pos.dy - 24), 9, vinePaint);
    canvas.drawCircle(Offset(pos.dx, pos.dy - 26), 8, vinePaint);

    // Hanging Purple Grape Clusters
    final grapePaint = Paint()..color = const Color(0xFF7C3AED);
    for (final gx in [-12.0, 0.0, 12.0]) {
      final gp = Offset(pos.dx + gx, pos.dy - 18);
      canvas.drawCircle(gp, 2.5, grapePaint);
      canvas.drawCircle(gp + const Offset(-2, 3), 2.0, grapePaint);
      canvas.drawCircle(gp + const Offset(2, 3), 2.0, grapePaint);
      canvas.drawCircle(gp + const Offset(0, 6), 1.8, grapePaint);
    }
  }

  // -------------------------------------------------------------
  // 🛣️ SEAMLESS GAPLESS AUTOTILED ROAD RENDERERS
  // -------------------------------------------------------------

  bool _isRoadAt(int targetGx, int targetGy) {
    for (final chunk in chunks.values) {
      if (!chunk.isUnlocked) continue;
      for (final item in chunk.placedItems) {
        final itemGx = chunk.chunkX * 20 + item.localGridX;
        final itemGy = chunk.chunkY * 20 + item.localGridY;
        if (targetGx >= itemGx &&
            targetGx < itemGx + item.sizeX &&
            targetGy >= itemGy &&
            targetGy < itemGy + item.sizeY) {
          if (item.catalogId.contains('road') ||
              item.catalogId.contains('path') ||
              item.catalogId.contains('trail') ||
              item.catalogId == 'marble_plaza' ||
              item.catalogId == 'grand_fountain') {
            return true;
          }
        }
      }
    }
    return false;
  }

  void _renderSmartConnectedRoad(
      Canvas canvas, Offset centerPos, ConstructionItem item, int cx, int cy) {
    final gx = cx * 20 + item.localGridX;
    final gy = cy * 20 + item.localGridY;

    // 100% Mathematically Exact Diamond Footprint (Zero gaps with adjacent cells)
    final pTop = Offset(toScreenX(gx.toDouble(), gy.toDouble()), toScreenY(gx.toDouble(), gy.toDouble()));
    final pRight = Offset(toScreenX((gx + item.sizeX).toDouble(), gy.toDouble()), toScreenY((gx + item.sizeX).toDouble(), gy.toDouble()));
    final pBottom = Offset(toScreenX((gx + item.sizeX).toDouble(), (gy + item.sizeY).toDouble()), toScreenY((gx + item.sizeX).toDouble(), (gy + item.sizeY).toDouble()));
    final pLeft = Offset(toScreenX(gx.toDouble(), (gy + item.sizeY).toDouble()), toScreenY(gx.toDouble(), (gy + item.sizeY).toDouble()));

    // 4 Cardinal Neighbors:
    // NE: (gx, gy - 1) -> shares pTop to pRight
    // SE: (gx + 1, gy) -> shares pRight to pBottom
    // SW: (gx, gy + 1) -> shares pBottom to pLeft
    // NW: (gx - 1, gy) -> shares pLeft to pTop
    final hasNE = _isRoadAt(gx, gy - 1);
    final hasSE = _isRoadAt(gx + 1, gy);
    final hasSW = _isRoadAt(gx, gy + 1);
    final hasNW = _isRoadAt(gx - 1, gy);

    final neighborCount = (hasNE ? 1 : 0) + (hasSE ? 1 : 0) + (hasSW ? 1 : 0) + (hasNW ? 1 : 0);

    if (item.catalogId == 'marble_plaza') {
      _renderSeamlessMarblePlaza(canvas, pTop, pRight, pBottom, pLeft, centerPos, hasNE, hasSE, hasSW, hasNW);
    } else if (item.catalogId == 'cobblestone_path') {
      _renderSeamlessCobblestone(canvas, pTop, pRight, pBottom, pLeft, centerPos, hasNE, hasSE, hasSW, hasNW);
    } else if (item.catalogId == 'terracotta_brick_path') {
      _renderSeamlessTerracotta(canvas, pTop, pRight, pBottom, pLeft, centerPos, hasNE, hasSE, hasSW, hasNW);
    } else if (item.catalogId == 'dirt_trail') {
      _renderSeamlessDirtTrail(canvas, pTop, pRight, pBottom, pLeft, centerPos, hasNE, hasSE, hasSW, hasNW);
    } else {
      // Ancient stone road (Kadim Taş Cadde) & Road Bends / Junctions
      _renderSeamlessStoneRoad(canvas, pTop, pRight, pBottom, pLeft, centerPos, hasNE, hasSE, hasSW, hasNW, item.catalogId, neighborCount);
    }
  }

  void _renderSeamlessStoneRoad(
    Canvas canvas,
    Offset pTop,
    Offset pRight,
    Offset pBottom,
    Offset pLeft,
    Offset pCenter,
    bool hasNE,
    bool hasSE,
    bool hasSW,
    bool hasNW,
    String catalogId,
    int neighborCount,
  ) {
    final fullTile = Path()
      ..moveTo(pTop.dx, pTop.dy)
      ..lineTo(pRight.dx, pRight.dy)
      ..lineTo(pBottom.dx, pBottom.dy)
      ..lineTo(pLeft.dx, pLeft.dy)
      ..close();

    // 1. Full Seamless Sandstone Base (covers 100% of grid cell without gaps)
    canvas.drawPath(fullTile, Paint()..color = const Color(0xFFD9CAB3));

    // 2. Corner Turn / Bezier Curved Road Rendering
    final isCornerTurn = catalogId == 'road_curved_bend' ||
        (hasNE && hasSE && !hasSW && !hasNW) ||
        (hasNW && hasSW && !hasNE && !hasSE) ||
        (hasNE && hasNW && !hasSE && !hasSW) ||
        (hasSE && hasSW && !hasNE && !hasNW);

    if (isCornerTurn) {
      _renderBezierCurvedPavement(canvas, pTop, pRight, pBottom, pLeft, pCenter, hasNE, hasSE, hasSW, hasNW);
      return;
    }

    // 3. Junction (T-Junction or 4-Way Crossroad)
    if (catalogId == 'road_crossroad' || catalogId == 'road_t_junction' || neighborCount >= 3) {
      _renderJunctionMedallion(canvas, pTop, pRight, pBottom, pLeft, pCenter, hasNE, hasSE, hasSW, hasNW);
      return;
    }

    // 4. Straight Pavement Courses (along active road direction)
    final mortarPaint = Paint()
      ..color = const Color(0xFF9E8B75)
      ..strokeWidth = 1.2;

    if (hasNE || hasSW) {
      // Longitudinal stone slabs running along NE <-> SW
      final l1Start = Offset.lerp(pTop, pLeft, 0.33)!;
      final l1End = Offset.lerp(pRight, pBottom, 0.33)!;
      final l2Start = Offset.lerp(pTop, pLeft, 0.67)!;
      final l2End = Offset.lerp(pRight, pBottom, 0.67)!;

      canvas.drawLine(l1Start, l1End, mortarPaint);
      canvas.drawLine(l2Start, l2End, mortarPaint);

      // Transverse joints
      for (double t = 0.25; t <= 0.75; t += 0.25) {
        final jStart = Offset.lerp(pTop, pRight, t)!;
        final jEnd = Offset.lerp(pLeft, pBottom, t)!;
        canvas.drawLine(Offset.lerp(jStart, jEnd, 0.33)!, Offset.lerp(jStart, jEnd, 0.67)!, mortarPaint);
      }
    } else if (hasNW || hasSE) {
      // Longitudinal stone slabs running along NW <-> SE
      final l1Start = Offset.lerp(pTop, pRight, 0.33)!;
      final l1End = Offset.lerp(pLeft, pBottom, 0.33)!;
      final l2Start = Offset.lerp(pTop, pRight, 0.67)!;
      final l2End = Offset.lerp(pLeft, pBottom, 0.67)!;

      canvas.drawLine(l1Start, l1End, mortarPaint);
      canvas.drawLine(l2Start, l2End, mortarPaint);

      // Transverse joints
      for (double t = 0.25; t <= 0.75; t += 0.25) {
        final jStart = Offset.lerp(pTop, pLeft, t)!;
        final jEnd = Offset.lerp(pRight, pBottom, t)!;
        canvas.drawLine(Offset.lerp(jStart, jEnd, 0.33)!, Offset.lerp(jStart, jEnd, 0.67)!, mortarPaint);
      }
    } else {
      // Single isolated tile: neat grid of cut slabs
      final m1 = Offset.lerp(pTop, pBottom, 0.5)!;
      canvas.drawLine(Offset.lerp(pLeft, pRight, 0.2)!, Offset.lerp(pLeft, pRight, 0.8)!, mortarPaint);
    }

    // 5. Smart Autotiled Outer Kerbs (Only drawn on outer grass boundaries)
    _drawSmartOuterKerbs(canvas, pTop, pRight, pBottom, pLeft, hasNE, hasSE, hasSW, hasNW, const Color(0xFF786242), const Color(0xFFD4AF37));
  }

  void _renderBezierCurvedPavement(
    Canvas canvas,
    Offset pTop,
    Offset pRight,
    Offset pBottom,
    Offset pLeft,
    Offset pCenter,
    bool hasNE,
    bool hasSE,
    bool hasSW,
    bool hasNW,
  ) {
    final curbBasePaint = Paint()
      ..color = const Color(0xFF786242)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round;

    final curbGoldPaint = Paint()
      ..color = const Color(0xFFD4AF37)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round;

    final seamPaint = Paint()
      ..color = const Color(0xFF9E8B75)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    if (hasNE && hasSE) {
      // Outer corner at pLeft, inner corner at pRight
      final outerArc = Path()
        ..moveTo(pTop.dx, pTop.dy)
        ..quadraticBezierTo(pLeft.dx * 0.4 + pCenter.dx * 0.6, pLeft.dy * 0.4 + pCenter.dy * 0.6, pBottom.dx, pBottom.dy);

      final innerArc = Path()
        ..moveTo(pTop.dx * 0.6 + pRight.dx * 0.4, pTop.dy * 0.6 + pRight.dy * 0.4)
        ..quadraticBezierTo(pRight.dx, pRight.dy, pBottom.dx * 0.6 + pRight.dx * 0.4, pBottom.dy * 0.6 + pRight.dy * 0.4);

      final midArc = Path()
        ..moveTo(pTop.dx * 0.8 + pRight.dx * 0.2, pTop.dy * 0.8 + pRight.dy * 0.2)
        ..quadraticBezierTo(pCenter.dx, pCenter.dy, pBottom.dx * 0.8 + pRight.dx * 0.2, pBottom.dy * 0.8 + pRight.dy * 0.2);

      canvas.drawPath(midArc, seamPaint);
      canvas.drawPath(outerArc, curbBasePaint);
      canvas.drawPath(outerArc, curbGoldPaint);
      canvas.drawPath(innerArc, curbBasePaint);
      canvas.drawPath(innerArc, curbGoldPaint);
    } else if (hasNW && hasSW) {
      // Outer corner at pRight, inner corner at pLeft
      final outerArc = Path()
        ..moveTo(pTop.dx, pTop.dy)
        ..quadraticBezierTo(pRight.dx * 0.4 + pCenter.dx * 0.6, pRight.dy * 0.4 + pCenter.dy * 0.6, pBottom.dx, pBottom.dy);

      final innerArc = Path()
        ..moveTo(pTop.dx * 0.6 + pLeft.dx * 0.4, pTop.dy * 0.6 + pLeft.dy * 0.4)
        ..quadraticBezierTo(pLeft.dx, pLeft.dy, pBottom.dx * 0.6 + pLeft.dx * 0.4, pBottom.dy * 0.6 + pLeft.dy * 0.4);

      final midArc = Path()
        ..moveTo(pTop.dx * 0.8 + pLeft.dx * 0.2, pTop.dy * 0.8 + pLeft.dy * 0.2)
        ..quadraticBezierTo(pCenter.dx, pCenter.dy, pBottom.dx * 0.8 + pLeft.dx * 0.2, pBottom.dy * 0.8 + pLeft.dy * 0.2);

      canvas.drawPath(midArc, seamPaint);
      canvas.drawPath(outerArc, curbBasePaint);
      canvas.drawPath(outerArc, curbGoldPaint);
      canvas.drawPath(innerArc, curbBasePaint);
      canvas.drawPath(innerArc, curbGoldPaint);
    } else if (hasNE && hasNW) {
      // Outer corner at pBottom, inner corner at pTop
      final outerArc = Path()
        ..moveTo(pLeft.dx, pLeft.dy)
        ..quadraticBezierTo(pBottom.dx * 0.4 + pCenter.dx * 0.6, pBottom.dy * 0.4 + pCenter.dy * 0.6, pRight.dx, pRight.dy);

      final innerArc = Path()
        ..moveTo(pLeft.dx * 0.6 + pTop.dx * 0.4, pLeft.dy * 0.6 + pTop.dy * 0.4)
        ..quadraticBezierTo(pTop.dx, pTop.dy, pRight.dx * 0.6 + pTop.dx * 0.4, pRight.dy * 0.6 + pTop.dy * 0.4);

      final midArc = Path()
        ..moveTo(pLeft.dx * 0.8 + pTop.dx * 0.2, pLeft.dy * 0.8 + pTop.dy * 0.2)
        ..quadraticBezierTo(pCenter.dx, pCenter.dy, pRight.dx * 0.8 + pTop.dx * 0.2, pRight.dy * 0.8 + pTop.dy * 0.2);

      canvas.drawPath(midArc, seamPaint);
      canvas.drawPath(outerArc, curbBasePaint);
      canvas.drawPath(outerArc, curbGoldPaint);
      canvas.drawPath(innerArc, curbBasePaint);
      canvas.drawPath(innerArc, curbGoldPaint);
    } else {
      // SE & SW turn: Outer corner at pTop, inner corner at pBottom
      final outerArc = Path()
        ..moveTo(pLeft.dx, pLeft.dy)
        ..quadraticBezierTo(pTop.dx * 0.4 + pCenter.dx * 0.6, pTop.dy * 0.4 + pCenter.dy * 0.6, pRight.dx, pRight.dy);

      final innerArc = Path()
        ..moveTo(pLeft.dx * 0.6 + pBottom.dx * 0.4, pLeft.dy * 0.6 + pBottom.dy * 0.4)
        ..quadraticBezierTo(pBottom.dx, pBottom.dy, pRight.dx * 0.6 + pBottom.dx * 0.4, pRight.dy * 0.6 + pBottom.dy * 0.4);

      final midArc = Path()
        ..moveTo(pLeft.dx * 0.8 + pBottom.dx * 0.2, pLeft.dy * 0.8 + pBottom.dy * 0.2)
        ..quadraticBezierTo(pCenter.dx, pCenter.dy, pRight.dx * 0.8 + pBottom.dx * 0.2, pRight.dy * 0.8 + pBottom.dy * 0.2);

      canvas.drawPath(midArc, seamPaint);
      canvas.drawPath(outerArc, curbBasePaint);
      canvas.drawPath(outerArc, curbGoldPaint);
      canvas.drawPath(innerArc, curbBasePaint);
      canvas.drawPath(innerArc, curbGoldPaint);
    }
  }

  void _renderJunctionMedallion(
    Canvas canvas,
    Offset pTop,
    Offset pRight,
    Offset pBottom,
    Offset pLeft,
    Offset pCenter,
    bool hasNE,
    bool hasSE,
    bool hasSW,
    bool hasNW,
  ) {
    // Center decorative mosaic medallion
    canvas.drawOval(
      Rect.fromCenter(center: pCenter, width: 26, height: 13),
      Paint()..color = const Color(0xFFB45309),
    );
    canvas.drawOval(
      Rect.fromCenter(center: pCenter, width: 18, height: 9),
      Paint()..color = const Color(0xFFF59E0B),
    );
    canvas.drawCircle(pCenter, 3.0, Paint()..color = const Color(0xFFFEF08A));

    // Radial crossing grooves
    final seamPaint = Paint()
      ..color = const Color(0xFF9E8B75)
      ..strokeWidth = 1.4;

    if (hasNE) canvas.drawLine(pCenter, Offset.lerp(pTop, pRight, 0.5)!, seamPaint);
    if (hasSE) canvas.drawLine(pCenter, Offset.lerp(pRight, pBottom, 0.5)!, seamPaint);
    if (hasSW) canvas.drawLine(pCenter, Offset.lerp(pBottom, pLeft, 0.5)!, seamPaint);
    if (hasNW) canvas.drawLine(pCenter, Offset.lerp(pLeft, pTop, 0.5)!, seamPaint);

    _drawSmartOuterKerbs(canvas, pTop, pRight, pBottom, pLeft, hasNE, hasSE, hasSW, hasNW, const Color(0xFF786242), const Color(0xFFD4AF37));
  }

  void _drawSmartOuterKerbs(
    Canvas canvas,
    Offset pTop,
    Offset pRight,
    Offset pBottom,
    Offset pLeft,
    bool hasNE,
    bool hasSE,
    bool hasSW,
    bool hasNW,
    Color baseColor,
    Color highlightColor,
  ) {
    final kerbPaint = Paint()
      ..color = baseColor
      ..strokeWidth = 2.8
      ..strokeCap = StrokeCap.round;

    final highlightPaint = Paint()
      ..color = highlightColor
      ..strokeWidth = 1.0
      ..strokeCap = StrokeCap.round;

    // NE Edge: pTop -> pRight (closed if !hasNE)
    if (!hasNE) {
      canvas.drawLine(pTop, pRight, kerbPaint);
      canvas.drawLine(pTop, pRight, highlightPaint);
    }
    // SE Edge: pRight -> pBottom (closed if !hasSE)
    if (!hasSE) {
      canvas.drawLine(pRight, pBottom, kerbPaint);
      canvas.drawLine(pRight, pBottom, highlightPaint);
    }
    // SW Edge: pBottom -> pLeft (closed if !hasSW)
    if (!hasSW) {
      canvas.drawLine(pBottom, pLeft, kerbPaint);
      canvas.drawLine(pBottom, pLeft, highlightPaint);
    }
    // NW Edge: pLeft -> pTop (closed if !hasNW)
    if (!hasNW) {
      canvas.drawLine(pLeft, pTop, kerbPaint);
      canvas.drawLine(pLeft, pTop, highlightPaint);
    }
  }

  void _renderSeamlessCobblestone(
    Canvas canvas,
    Offset pTop,
    Offset pRight,
    Offset pBottom,
    Offset pLeft,
    Offset pCenter,
    bool hasNE,
    bool hasSE,
    bool hasSW,
    bool hasNW,
  ) {
    final fullTile = Path()
      ..moveTo(pTop.dx, pTop.dy)
      ..lineTo(pRight.dx, pRight.dy)
      ..lineTo(pBottom.dx, pBottom.dy)
      ..lineTo(pLeft.dx, pLeft.dy)
      ..close();

    // Dark slate mortar base covering full tile
    canvas.drawPath(fullTile, Paint()..color = const Color(0xFF334155));

    // Full coverage cobblestones
    final stonePaints = [
      Paint()..color = const Color(0xFF94A3B8),
      Paint()..color = const Color(0xFFCBD5E1),
      Paint()..color = const Color(0xFF64748B),
      Paint()..color = const Color(0xFFE2E8F0),
    ];

    final positions = [
      Offset.lerp(pTop, pCenter, 0.4)!,
      Offset.lerp(pBottom, pCenter, 0.4)!,
      Offset.lerp(pLeft, pCenter, 0.4)!,
      Offset.lerp(pRight, pCenter, 0.4)!,
      pCenter,
      Offset.lerp(pTop, pRight, 0.5)!,
      Offset.lerp(pRight, pBottom, 0.5)!,
      Offset.lerp(pBottom, pLeft, 0.5)!,
      Offset.lerp(pLeft, pTop, 0.5)!,
    ];

    for (int i = 0; i < positions.length; i++) {
      final pos = positions[i];
      final paint = stonePaints[i % stonePaints.length];
      canvas.drawOval(Rect.fromCenter(center: pos, width: 11, height: 6.5), paint);
      canvas.drawOval(
        Rect.fromCenter(center: pos + const Offset(0, -1), width: 7, height: 3.5),
        Paint()..color = Colors.white.withValues(alpha: 0.35),
      );
    }

    _drawSmartOuterKerbs(canvas, pTop, pRight, pBottom, pLeft, hasNE, hasSE, hasSW, hasNW, const Color(0xFF475569), const Color(0xFF94A3B8));
  }

  void _renderSeamlessTerracotta(
    Canvas canvas,
    Offset pTop,
    Offset pRight,
    Offset pBottom,
    Offset pLeft,
    Offset pCenter,
    bool hasNE,
    bool hasSE,
    bool hasSW,
    bool hasNW,
  ) {
    final fullTile = Path()
      ..moveTo(pTop.dx, pTop.dy)
      ..lineTo(pRight.dx, pRight.dy)
      ..lineTo(pBottom.dx, pBottom.dy)
      ..lineTo(pLeft.dx, pLeft.dy)
      ..close();

    // Terracotta brick base
    canvas.drawPath(fullTile, Paint()..color = const Color(0xFFB45309));

    // Herringbone brick seams
    final brickPaint = Paint()
      ..color = const Color(0xFF78350F)
      ..strokeWidth = 1.2;

    canvas.drawLine(Offset.lerp(pTop, pLeft, 0.5)!, Offset.lerp(pRight, pBottom, 0.5)!, brickPaint);
    canvas.drawLine(Offset.lerp(pTop, pRight, 0.5)!, Offset.lerp(pLeft, pBottom, 0.5)!, brickPaint);

    _drawSmartOuterKerbs(canvas, pTop, pRight, pBottom, pLeft, hasNE, hasSE, hasSW, hasNW, const Color(0xFF9A3412), const Color(0xFFF59E0B));
  }

  void _renderSeamlessDirtTrail(
    Canvas canvas,
    Offset pTop,
    Offset pRight,
    Offset pBottom,
    Offset pLeft,
    Offset pCenter,
    bool hasNE,
    bool hasSE,
    bool hasSW,
    bool hasNW,
  ) {
    final fullTile = Path()
      ..moveTo(pTop.dx, pTop.dy)
      ..lineTo(pRight.dx, pRight.dy)
      ..lineTo(pBottom.dx, pBottom.dy)
      ..lineTo(pLeft.dx, pLeft.dy)
      ..close();

    // Rich packed earth covering the whole diamond seamlessly
    canvas.drawPath(
      fullTile,
      Paint()..color = const Color(0xFF6B4E31),
    );

    // Inner trampled pathway
    final innerPath = Path();
    if (hasNE || hasSW) {
      innerPath.moveTo(Offset.lerp(pTop, pLeft, 0.2)!.dx, Offset.lerp(pTop, pLeft, 0.2)!.dy);
      innerPath.lineTo(Offset.lerp(pTop, pRight, 0.2)!.dx, Offset.lerp(pTop, pRight, 0.2)!.dy);
      innerPath.lineTo(Offset.lerp(pBottom, pRight, 0.2)!.dx, Offset.lerp(pBottom, pRight, 0.2)!.dy);
      innerPath.lineTo(Offset.lerp(pBottom, pLeft, 0.2)!.dx, Offset.lerp(pBottom, pLeft, 0.2)!.dy);
      innerPath.close();
    } else {
      innerPath.addOval(Rect.fromCenter(center: pCenter, width: 44, height: 22));
    }
    canvas.drawPath(innerPath, Paint()..color = const Color(0xFF523B22));

    // Embedded trail pebbles
    canvas.drawCircle(pCenter + const Offset(-8, -3), 2.0, Paint()..color = const Color(0xFF9E8770));
    canvas.drawCircle(pCenter + const Offset(9, 4), 1.8, Paint()..color = const Color(0xFFB8A28B));
    canvas.drawCircle(pCenter + const Offset(3, -5), 1.5, Paint()..color = const Color(0xFF8C7355));
  }

  void _renderSeamlessMarblePlaza(
    Canvas canvas,
    Offset pTop,
    Offset pRight,
    Offset pBottom,
    Offset pLeft,
    Offset pCenter,
    bool hasNE,
    bool hasSE,
    bool hasSW,
    bool hasNW,
  ) {
    final fullTile = Path()
      ..moveTo(pTop.dx, pTop.dy)
      ..lineTo(pRight.dx, pRight.dy)
      ..lineTo(pBottom.dx, pBottom.dy)
      ..lineTo(pLeft.dx, pLeft.dy)
      ..close();

    // Polished white marble base
    canvas.drawPath(fullTile, Paint()..color = const Color(0xFFF8FAFC));

    // Seljuk geometric 8-point star inlay
    final starRadiusX = 20.0;
    final starRadiusY = 10.0;
    canvas.drawOval(
      Rect.fromCenter(center: pCenter, width: starRadiusX * 2, height: starRadiusY * 2),
      Paint()..color = const Color(0xFF0284C7).withValues(alpha: 0.85),
    );
    canvas.drawOval(
      Rect.fromCenter(center: pCenter, width: starRadiusX * 1.3, height: starRadiusY * 1.3),
      Paint()..color = const Color(0xFFF59E0B),
    );
    canvas.drawCircle(pCenter, 3.5, Paint()..color = Colors.white);

    _drawSmartOuterKerbs(canvas, pTop, pRight, pBottom, pLeft, hasNE, hasSE, hasSW, hasNW, const Color(0xFFCBD5E1), const Color(0xFFD97706));
  }

  void _renderGrandFountain(Canvas canvas, Offset pos, int sx, int sy, int cx, int cy, ConstructionItem item) {
    // Seamless Marble Plaza base
    _renderSmartConnectedRoad(canvas, pos, item, cx, cy);

    // Octagonal Basin
    final basinCenter = pos + const Offset(0, -6);
    canvas.drawOval(
      Rect.fromCenter(center: basinCenter, width: 44, height: 22),
      Paint()..color = const Color(0xFF64748B),
    );
    canvas.drawOval(
      Rect.fromCenter(center: basinCenter, width: 40, height: 20),
      Paint()..color = const Color(0xFFCBD5E1),
    );

    // Clear Turquoise Animated Water
    final waterColor = Color.lerp(
      const Color(0xFF06B6D4),
      const Color(0xFF0891B2),
      (sin(globalTime * 3.0) + 1.0) / 2.0,
    )!;
    canvas.drawOval(
      Rect.fromCenter(center: basinCenter, width: 34, height: 16),
      Paint()..color = waterColor,
    );

    // Water Ripple Rings
    final rippleR = (globalTime * 14.0) % 16.0;
    canvas.drawOval(
      Rect.fromCenter(center: basinCenter, width: rippleR * 2, height: rippleR),
      Paint()
        ..color = Colors.white.withValues(alpha: (1.0 - rippleR / 16.0) * 0.5)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );

    // Tiered Center Spout
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: basinCenter + const Offset(0, -10), width: 8, height: 16),
        const Radius.circular(3),
      ),
      Paint()..color = const Color(0xFFE2E8F0),
    );
    canvas.drawOval(
      Rect.fromCenter(center: basinCenter + const Offset(0, -18), width: 14, height: 6),
      Paint()..color = const Color(0xFFF59E0B),
    );

    // Water Jet Spray
    final sprayPaint = Paint()..color = Colors.white.withValues(alpha: 0.85);
    final sprayHeight = 8.0 + sin(globalTime * 6.0) * 2.0;
    canvas.drawCircle(basinCenter + Offset(0, -20 - sprayHeight), 2.5, sprayPaint);
    canvas.drawCircle(basinCenter + Offset(-3, -18 - sprayHeight * 0.6), 1.5, sprayPaint);
    canvas.drawCircle(basinCenter + Offset(3, -18 - sprayHeight * 0.6), 1.5, sprayPaint);
  }

  // -------------------------------------------------------------
  // 🏛️ 2.5D ISOMETRIC BUILDING RENDERERS
  // -------------------------------------------------------------

  void _renderScribeHut(Canvas canvas, Offset pos, double health) {
    // 1. Lower Stone Floor (Ashlar masonry)
    final stoneLeft = Color.lerp(const Color(0xFF6B5842), const Color(0xFF8C7355), health)!;
    final stoneRight = Color.lerp(const Color(0xFF8A7359), const Color(0xFFB89B72), health)!;
    final stoneTop = Color.lerp(const Color(0xFFB59A7A), const Color(0xFFDCC4A4), health)!;

    // Stone Base Prism
    _drawIsoPrism(
      canvas,
      center: pos + const Offset(0, -10),
      width: 38,
      depth: 26,
      height: 18,
      leftColor: stoneLeft,
      rightColor: stoneRight,
      topColor: stoneTop,
    );

    // Arched Wooden Door on Right Face
    final doorCenter = pos + const Offset(7, -8);
    final doorPath = Path()
      ..moveTo(doorCenter.dx - 5, doorCenter.dy + 6)
      ..lineTo(doorCenter.dx - 5, doorCenter.dy - 6)
      ..quadraticBezierTo(doorCenter.dx, doorCenter.dy - 12, doorCenter.dx + 5, doorCenter.dy - 6)
      ..lineTo(doorCenter.dx + 5, doorCenter.dy + 6)
      ..close();
    canvas.drawPath(doorPath, Paint()..color = const Color(0xFF382312));
    // Door brass handle & studs
    canvas.drawCircle(doorCenter + const Offset(2, -1), 1.0, Paint()..color = const Color(0xFFF59E0B));

    // Animated Wall Lantern
    final lanternPos = pos + const Offset(-12, -14);
    canvas.drawCircle(lanternPos, 2.5, Paint()..color = const Color(0xFF4A3B2C));
    final flicker = (sin(globalTime * 8.0) + 1.0) / 2.0;
    canvas.drawCircle(
      lanternPos + const Offset(0, 1),
      4.0 + flicker * 2.0,
      Paint()..color = const Color(0xFFF59E0B).withValues(alpha: 0.35 + flicker * 0.25),
    );
    canvas.drawCircle(lanternPos + const Offset(0, 1), 1.8, Paint()..color = const Color(0xFFFEF08A));

    // 2. Upper Timber Cumba (Overhanging Bay Window)
    final timberLeft = const Color(0xFF45220D);
    final timberRight = const Color(0xFF6B3A19);
    final timberTop = const Color(0xFF854D27);

    _drawIsoPrism(
      canvas,
      center: pos + const Offset(0, -28),
      width: 44,
      depth: 30,
      height: 18,
      leftColor: timberLeft,
      rightColor: timberRight,
      topColor: timberTop,
    );

    // Timber corbels under Cumba
    final corbelPaint = Paint()..color = const Color(0xFF2E1708)..strokeWidth = 2.0;
    canvas.drawLine(pos + const Offset(-16, -19), pos + const Offset(-12, -12), corbelPaint);
    canvas.drawLine(pos + const Offset(16, -19), pos + const Offset(12, -12), corbelPaint);

    // Glowing Lattice Windows on Cumba
    final winRect = Rect.fromCenter(center: pos + const Offset(8, -28), width: 14, height: 9);
    canvas.drawRRect(RRect.fromRectAndRadius(winRect, const Radius.circular(2)), Paint()..color = const Color(0xFFFEF08A));
    // Window grille
    final grillePaint = Paint()..color = const Color(0xFF382312)..strokeWidth = 0.8;
    canvas.drawLine(winRect.topCenter, winRect.bottomCenter, grillePaint);
    canvas.drawLine(winRect.centerLeft, winRect.centerRight, grillePaint);

    // 3. Terracotta Ottoman Dome with Crescent Alem
    final domeCenter = pos + const Offset(0, -37);
    final domePath = Path()
      ..moveTo(domeCenter.dx - 20, domeCenter.dy)
      ..quadraticBezierTo(domeCenter.dx - 12, domeCenter.dy - 22, domeCenter.dx, domeCenter.dy - 26)
      ..quadraticBezierTo(domeCenter.dx + 12, domeCenter.dy - 22, domeCenter.dx + 20, domeCenter.dy)
      ..close();

    canvas.drawPath(domePath, Paint()..color = const Color(0xFFB45309));

    // Dome Highlight & Ribs
    final ribPaint = Paint()
      ..color = const Color(0xFFD97706)
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;
    canvas.drawPath(domePath, ribPaint);
    canvas.drawLine(domeCenter + const Offset(-8, 0), domeCenter + const Offset(0, -26), ribPaint);
    canvas.drawLine(domeCenter + const Offset(8, 0), domeCenter + const Offset(0, -26), ribPaint);

    // Golden Alem (Crescent Finial)
    final alemPos = domeCenter + const Offset(0, -28);
    canvas.drawLine(alemPos, alemPos + const Offset(0, -6), Paint()..color = const Color(0xFFF59E0B)..strokeWidth = 1.5);
    canvas.drawCircle(alemPos + const Offset(0, -7), 2.2, Paint()..color = const Color(0xFFFBBF24));
  }

  void _renderObservatory(Canvas canvas, Offset pos, double health) {
    final stoneDark = Color.lerp(const Color(0xFF1E293B), const Color(0xFF334155), health)!;
    final stoneMid = Color.lerp(const Color(0xFF334155), const Color(0xFF475569), health)!;
    final stoneLight = Color.lerp(const Color(0xFF475569), const Color(0xFF64748B), health)!;

    // 1. Lower Octagonal Fortress Tower Base
    _drawIsoPrism(
      canvas,
      center: pos + const Offset(0, -12),
      width: 52,
      depth: 34,
      height: 22,
      leftColor: stoneDark,
      rightColor: stoneMid,
      topColor: stoneLight,
    );

    // Glowing Arcane Glyphs on base
    final glyphPulse = (sin(globalTime * 3.5) + 1.0) / 2.0;
    final runePaint = Paint()
      ..color = AppColors.cyanAccent.withValues(alpha: 0.6 + glyphPulse * 0.4)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    canvas.drawCircle(pos + const Offset(-14, -12), 2.5, runePaint);
    canvas.drawCircle(pos + const Offset(14, -12), 2.5, runePaint);

    // 2. Middle Observation Gallery with Brass Railing
    _drawIsoPrism(
      canvas,
      center: pos + const Offset(0, -28),
      width: 42,
      depth: 28,
      height: 14,
      leftColor: const Color(0xFF0F172A),
      rightColor: const Color(0xFF1E293B),
      topColor: const Color(0xFF334155),
    );

    // Brass Astrolabe Rings rotating on the terrace
    final astrolabeAngle = globalTime * 1.2;
    final astroCenter = pos + const Offset(-12, -32);
    canvas.drawOval(
      Rect.fromCenter(center: astroCenter, width: 14 * cos(astrolabeAngle).abs() + 4, height: 10),
      Paint()
        ..color = const Color(0xFFF59E0B)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
    canvas.drawCircle(astroCenter, 2.0, Paint()..color = const Color(0xFFFDE047));

    // 3. Midnight Blue Glass Dome with Aperture
    final domeCenter = pos + const Offset(4, -40);
    final domeRect = Rect.fromCenter(center: domeCenter, width: 34, height: 28);

    canvas.drawArc(domeRect, pi, pi, true, Paint()..color = const Color(0xFF172554));

    // Polished Copper Dome Ribs
    final ribPaint = Paint()
      ..color = const Color(0xFFB45309)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    canvas.drawArc(domeRect, pi, pi, false, ribPaint);
    canvas.drawLine(domeCenter + const Offset(-9, 0), domeCenter + const Offset(0, -14), ribPaint);
    canvas.drawLine(domeCenter + const Offset(9, 0), domeCenter + const Offset(0, -14), ribPaint);

    // 4. Large Astronomical Brass Telescope Angled Upwards (45 deg)
    final scopeStart = domeCenter + const Offset(-2, -6);
    final scopeEnd = domeCenter + const Offset(18, -26);

    // Shadow & Body
    final scopePaint = Paint()
      ..color = const Color(0xFFF59E0B)
      ..strokeWidth = 4.5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(scopeStart, scopeEnd, scopePaint);

    // Lens Barrel & Optics Highlight
    canvas.drawLine(
      scopeStart + const Offset(4, -4),
      scopeEnd,
      Paint()
        ..color = const Color(0xFFFDE047)
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(scopeEnd, 3.5, Paint()..color = const Color(0xFFD97706));
    canvas.drawCircle(scopeEnd, 2.0, Paint()..color = AppColors.cyanAccent);

    // Lens Sparkle / Flare
    final flare = (sin(globalTime * 5.0) + 1.0) / 2.0;
    canvas.drawCircle(
      scopeEnd,
      4.0 + flare * 2.0,
      Paint()..color = Colors.white.withValues(alpha: 0.4 + flare * 0.4),
    );
  }

  void _renderAncientArchive(Canvas canvas, Offset pos, double health) {
    final marbleLeft = Color.lerp(const Color(0xFF94A3B8), const Color(0xFFCBD5E1), health)!;
    final marbleRight = Color.lerp(const Color(0xFFCBD5E1), const Color(0xFFE2E8F0), health)!;
    final marbleTop = Color.lerp(const Color(0xFFE2E8F0), Colors.white, health)!;

    // 1. Raised Marble Stylobate Podium & Front Steps
    _drawIsoPrism(
      canvas,
      center: pos + const Offset(0, -6),
      width: 56,
      depth: 38,
      height: 10,
      leftColor: marbleLeft,
      rightColor: marbleRight,
      topColor: marbleTop,
    );

    // Front Steps
    for (int s = 0; s < 3; s++) {
      final stepY = pos.dy - 2 + s * 2.0;
      canvas.drawLine(
        Offset(pos.dx - 14 + s * 2.0, stepY),
        Offset(pos.dx + 14 - s * 2.0, stepY),
        Paint()..color = const Color(0xFF94A3B8)..strokeWidth = 1.5,
      );
    }

    // 2. Shaded Portico Interior (Bookshelves & Candlelight glow)
    final porticoRect = Rect.fromCenter(center: pos + const Offset(0, -22), width: 44, height: 22);
    canvas.drawRect(porticoRect, Paint()..color = const Color(0xFF0F172A));

    // Wooden Scroll Shelves inside
    final shelfPaint = Paint()..color = const Color(0xFF78350F)..strokeWidth = 1.2;
    canvas.drawLine(porticoRect.centerLeft + const Offset(4, -4), porticoRect.centerRight + const Offset(-4, -4), shelfPaint);
    canvas.drawLine(porticoRect.centerLeft + const Offset(4, 4), porticoRect.centerRight + const Offset(-4, 4), shelfPaint);

    // Colorful parchment scrolls on shelves
    final scrollColors = [Colors.amber, Colors.redAccent, Colors.cyanAccent, Colors.purpleAccent];
    for (int sc = 0; sc < 6; sc++) {
      final scX = porticoRect.left + 8 + sc * 5.0;
      canvas.drawRect(
        Rect.fromLTWH(scX, porticoRect.top + 5, 3.5, 6),
        Paint()..color = scrollColors[sc % scrollColors.length],
      );
    }

    // Hanging Purple Velvet Banner in archway
    final bannerPath = Path()
      ..moveTo(pos.dx - 4, porticoRect.top)
      ..lineTo(pos.dx + 4, porticoRect.top)
      ..lineTo(pos.dx + 4, porticoRect.top + 12)
      ..lineTo(pos.dx, porticoRect.top + 16)
      ..lineTo(pos.dx - 4, porticoRect.top + 12)
      ..close();
    canvas.drawPath(bannerPath, Paint()..color = const Color(0xFF7C3AED));
    canvas.drawCircle(pos + Offset(0, porticoRect.top + 6), 1.5, Paint()..color = const Color(0xFFFBBF24));

    // 3. 6 Fluted Marble Columns with Corinthian Capitals
    final colPaint = Paint()..color = marbleRight;
    final colShadow = Paint()..color = marbleLeft;

    final colOffsets = [-20.0, -12.0, -4.0, 4.0, 12.0, 20.0];
    for (final cx in colOffsets) {
      final colTop = pos.dy - 34;
      final colBottom = pos.dy - 11;

      // Column Shaft
      canvas.drawRect(Rect.fromLTWH(pos.dx + cx - 2, colTop, 4, colBottom - colTop), colPaint);
      canvas.drawRect(Rect.fromLTWH(pos.dx + cx - 2, colTop, 1.5, colBottom - colTop), colShadow);

      // Corinthian Capital & Base Plinth
      canvas.drawRect(Rect.fromLTWH(pos.dx + cx - 3, colTop - 2, 6, 3), Paint()..color = const Color(0xFFF59E0B));
      canvas.drawRect(Rect.fromLTWH(pos.dx + cx - 3, colBottom - 1, 6, 2.5), Paint()..color = marbleTop);
    }

    // 4. Classical Triangular Pediment Roof (Tympanum & Gold Inscription)
    final roofTop = pos.dy - 50;
    final roofLeft = pos.dx - 26;
    final roofRight = pos.dx + 26;
    final roofEaves = pos.dy - 35;

    // Entablature beam
    canvas.drawRect(Rect.fromLTWH(roofLeft - 2, roofEaves - 3, (roofRight - roofLeft) + 4, 4), Paint()..color = marbleTop);

    // Pediment Triangle
    final pedimentPath = Path()
      ..moveTo(roofLeft, roofEaves - 3)
      ..lineTo(pos.dx, roofTop)
      ..lineTo(roofRight, roofEaves - 3)
      ..close();

    canvas.drawPath(pedimentPath, Paint()..color = const Color(0xFFB45309));
    canvas.drawPath(
      pedimentPath,
      Paint()
        ..color = marbleTop
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );

    // Gold Open Book / Quill Emblem in Pediment
    final emblemCenter = Offset(pos.dx, (roofTop + roofEaves) / 2);
    canvas.drawOval(Rect.fromCenter(center: emblemCenter, width: 10, height: 6), Paint()..color = const Color(0xFFF59E0B));
    canvas.drawCircle(emblemCenter, 2.0, Paint()..color = const Color(0xFFFEF08A));

    // Corner Stone Acroteria Finials
    canvas.drawCircle(Offset(roofLeft, roofEaves - 3), 2.5, Paint()..color = marbleTop);
    canvas.drawCircle(Offset(roofRight, roofEaves - 3), 2.5, Paint()..color = marbleTop);
    canvas.drawCircle(Offset(pos.dx, roofTop - 1), 3.0, Paint()..color = const Color(0xFFFBBF24));
  }

  void _renderHolyPool(Canvas canvas, Offset pos) {
    // 1. Heavy Stone Basin Border
    final basinCenter = pos + const Offset(0, -4);
    canvas.drawOval(
      Rect.fromCenter(center: basinCenter, width: 56, height: 28),
      Paint()..color = const Color(0xFF475569),
    );
    canvas.drawOval(
      Rect.fromCenter(center: basinCenter, width: 52, height: 25),
      Paint()..color = const Color(0xFF94A3B8),
    );

    // 2. Crystal Clear Deep Water Layer
    final waterColor = Color.lerp(
      const Color(0xFF0D9488),
      const Color(0xFF0F766E),
      (sin(globalTime * 2.5) + 1.0) / 2.0,
    )!;
    canvas.drawOval(
      Rect.fromCenter(center: basinCenter, width: 46, height: 20),
      Paint()..color = waterColor,
    );

    // Animated Caustic Sunbeams
    for (int i = 0; i < 3; i++) {
      final cX = basinCenter.dx + sin(globalTime * 2.0 + i * 2.0) * 12.0;
      final cY = basinCenter.dy + cos(globalTime * 2.0 + i * 2.0) * 4.0;
      canvas.drawOval(
        Rect.fromCenter(center: Offset(cX, cY), width: 10, height: 4),
        Paint()..color = Colors.white.withValues(alpha: 0.35)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
      );
    }

    // 3. Swimming Golden Koi / Sacred Fish
    final fishAngle = globalTime * 1.5;
    final fishX = basinCenter.dx + cos(fishAngle) * 14.0;
    final fishY = basinCenter.dy + sin(fishAngle) * 6.0;
    canvas.drawOval(
      Rect.fromCenter(center: Offset(fishX, fishY), width: 5, height: 2.2),
      Paint()..color = const Color(0xFFF97316),
    );

    // 4. Floating Water Lilies & Pink Lotus Blossoms
    final lilyPositions = [
      basinCenter + const Offset(-12, -3),
      basinCenter + const Offset(10, 4),
      basinCenter + const Offset(-4, 5),
    ];

    for (final lp in lilyPositions) {
      // Lily Pad
      canvas.drawOval(Rect.fromCenter(center: lp, width: 8, height: 4.5), Paint()..color = const Color(0xFF15803D));
      // Lotus Flower
      canvas.drawCircle(lp + const Offset(0, -1), 2.0, Paint()..color = const Color(0xFFF43F5E));
      canvas.drawCircle(lp + const Offset(0, -1), 1.0, Paint()..color = const Color(0xFFFDE047));
    }

    // 4 Corner Marble Urns
    final cornerUrns = [
      basinCenter + const Offset(-24, 0),
      basinCenter + const Offset(24, 0),
      basinCenter + const Offset(0, -12),
      basinCenter + const Offset(0, 12),
    ];
    for (final up in cornerUrns) {
      canvas.drawOval(Rect.fromCenter(center: up, width: 6, height: 4), Paint()..color = const Color(0xFFE2E8F0));
      canvas.drawCircle(up + const Offset(0, -3), 2.5, Paint()..color = const Color(0xFFCBD5E1));
    }
  }

  void _renderWorkerTent(Canvas canvas, Offset pos) {
    // Grand Ottoman/Seljuk Royal Otağ Tent
    final tentCenter = pos + const Offset(0, -10);

    // Ground rug / apron
    canvas.drawOval(Rect.fromCenter(center: pos, width: 44, height: 22), Paint()..color = const Color(0xFF78350F));

    // Striped Canvas Cone Body (Crimson & Amber)
    final tentLeft = tentCenter.dx - 22;
    final tentRight = tentCenter.dx + 22;
    final tentApex = tentCenter.dy - 28;

    final tentPath = Path()
      ..moveTo(tentLeft, tentCenter.dy + 8)
      ..lineTo(tentCenter.dx, tentApex)
      ..lineTo(tentRight, tentCenter.dy + 8)
      ..close();

    canvas.drawPath(tentPath, Paint()..color = const Color(0xFF991B1B));

    // Amber Stripes
    final stripePaint = Paint()..color = const Color(0xFFD97706)..strokeWidth = 3.5;
    canvas.drawLine(Offset(tentCenter.dx, tentApex), Offset(tentLeft + 8, tentCenter.dy + 8), stripePaint);
    canvas.drawLine(Offset(tentCenter.dx, tentApex), Offset(tentRight - 8, tentCenter.dy + 8), stripePaint);

    // Scalloped Gold Valance Trim
    final valanceY = tentCenter.dy + 8;
    for (int v = 0; v < 5; v++) {
      final vX = tentLeft + 4.5 + v * 8.5;
      canvas.drawCircle(Offset(vX, valanceY), 3.5, Paint()..color = const Color(0xFFF59E0B));
    }

    // Open Entrance Flap with dark interior
    final doorPath = Path()
      ..moveTo(tentCenter.dx - 6, valanceY)
      ..lineTo(tentCenter.dx, valanceY - 14)
      ..lineTo(tentCenter.dx + 6, valanceY)
      ..close();
    canvas.drawPath(doorPath, Paint()..color = const Color(0xFF1E293B));

    // Center Spearhead / Bronze Finial
    canvas.drawLine(
      Offset(tentCenter.dx, tentApex),
      Offset(tentCenter.dx, tentApex - 8),
      Paint()..color = const Color(0xFFF59E0B)..strokeWidth = 2.0,
    );
    canvas.drawCircle(Offset(tentCenter.dx, tentApex - 9), 3.0, Paint()..color = const Color(0xFFFDE047));

    // Guy Ropes & Pegs
    final ropePaint = Paint()..color = const Color(0xFFD4AF37)..strokeWidth = 1.0;
    canvas.drawLine(Offset(tentLeft, valanceY), Offset(tentLeft - 8, pos.dy + 2), ropePaint);
    canvas.drawLine(Offset(tentRight, valanceY), Offset(tentRight + 8, pos.dy + 2), ropePaint);
    canvas.drawCircle(Offset(tentLeft - 8, pos.dy + 2), 1.5, Paint()..color = const Color(0xFF451A03));
    canvas.drawCircle(Offset(tentRight + 8, pos.dy + 2), 1.5, Paint()..color = const Color(0xFF451A03));

    // Small Campfire with smoke
    final firePos = pos + const Offset(-18, 4);
    canvas.drawOval(Rect.fromCenter(center: firePos, width: 8, height: 4), Paint()..color = const Color(0xFF475569));
    final flamePulse = sin(globalTime * 10.0) * 1.5;
    canvas.drawCircle(firePos + Offset(0, -2 + flamePulse), 2.5, Paint()..color = const Color(0xFFEA580C));
    canvas.drawCircle(firePos + Offset(0, -3 + flamePulse), 1.5, Paint()..color = const Color(0xFFFEF08A));

    // Smoke curls
    final smokeY = firePos.dy - 6 - ((globalTime * 12.0) % 18.0);
    final smokeX = firePos.dx + sin(globalTime * 3.0) * 3.0;
    canvas.drawCircle(Offset(smokeX, smokeY), 2.0, Paint()..color = Colors.white.withValues(alpha: 0.35));
  }

  void _renderMarblePillar(Canvas canvas, Offset pos) {
    final marbleLight = const Color(0xFFFFFFFF);
    final marbleMid = const Color(0xFFE2E8F0);
    final marbleDark = const Color(0xFF94A3B8);

    // 1. Stepped Torus Base
    _drawIsoPrism(
      canvas,
      center: pos + const Offset(0, -3),
      width: 18,
      depth: 12,
      height: 6,
      leftColor: marbleDark,
      rightColor: marbleMid,
      topColor: marbleLight,
    );

    // 2. Fluted Column Shaft
    final shaftTop = pos.dy - 32;
    final shaftBottom = pos.dy - 6;
    canvas.drawRect(Rect.fromLTWH(pos.dx - 4.5, shaftTop, 9, shaftBottom - shaftTop), Paint()..color = marbleMid);
    canvas.drawRect(Rect.fromLTWH(pos.dx - 4.5, shaftTop, 3, shaftBottom - shaftTop), Paint()..color = marbleDark);

    // Fluting Grooves
    final flutePaint = Paint()..color = const Color(0xFFCBD5E1)..strokeWidth = 0.8;
    canvas.drawLine(Offset(pos.dx - 1.5, shaftTop), Offset(pos.dx - 1.5, shaftBottom), flutePaint);
    canvas.drawLine(Offset(pos.dx + 1.5, shaftTop), Offset(pos.dx + 1.5, shaftBottom), flutePaint);

    // Climbing Ivy Vines
    final ivyPaint = Paint()..color = const Color(0xFF16A34A)..strokeWidth = 1.2..style = PaintingStyle.stroke;
    final ivyPath = Path()
      ..moveTo(pos.dx - 4, shaftBottom)
      ..quadraticBezierTo(pos.dx + 4, (shaftTop + shaftBottom) / 2, pos.dx - 3, shaftTop + 6);
    canvas.drawPath(ivyPath, ivyPaint);
    // Ivy leaves
    canvas.drawCircle(Offset(pos.dx - 2, shaftBottom - 8), 1.5, Paint()..color = const Color(0xFF22C55E));
    canvas.drawCircle(Offset(pos.dx + 2, shaftBottom - 16), 1.8, Paint()..color = const Color(0xFF15803D));
    canvas.drawCircle(Offset(pos.dx - 1, shaftTop + 8), 1.5, Paint()..color = const Color(0xFF4ADE80));

    // 3. Corinthian Capital with Acanthus Leaves & Abacus
    _drawIsoPrism(
      canvas,
      center: pos + const Offset(0, -36),
      width: 16,
      depth: 10,
      height: 7,
      leftColor: const Color(0xFFD97706),
      rightColor: const Color(0xFFF59E0B),
      topColor: marbleLight,
    );
  }

  void _renderGenericBuilding(Canvas canvas, Offset pos, ConstructionItem item) {
    _drawIsoPrism(
      canvas,
      center: pos + const Offset(0, -14),
      width: 32,
      depth: 22,
      height: 18,
      leftColor: const Color(0xFF8C7355),
      rightColor: const Color(0xFFB89B72),
      topColor: const Color(0xFFD4AF37),
    );
  }

  // -------------------------------------------------------------
  // 🔨 DYNAMIC MULTI-STAGE CONSTRUCTION RENDERER (Scaffolding & VFX)
  // -------------------------------------------------------------

  void _renderScaffolding(Canvas canvas, Offset pos, ConstructionItem item) {
    final width = item.sizeX * 22.0;
    final height = item.sizeY * 24.0;
    final progress = item.constructionProgress;

    // 1. Stage-based Foundation & Rising Walls
    if (progress < 0.35) {
      // Early Stage: Stone Footing + Brick Pallets
      _drawIsoPrism(
        canvas,
        center: pos + const Offset(0, -4),
        width: width * 0.8,
        depth: width * 0.5,
        height: 6,
        leftColor: const Color(0xFF64748B),
        rightColor: const Color(0xFF94A3B8),
        topColor: const Color(0xFFCBD5E1),
      );
      // Pallet of terracotta bricks
      canvas.drawRect(
        Rect.fromLTWH(pos.dx + width * 0.3, pos.dy - 6, 8, 6),
        Paint()..color = const Color(0xFFB45309),
      );
    } else if (progress < 0.75) {
      // Mid Stage: Half-built masonry walls
      _drawIsoPrism(
        canvas,
        center: pos + Offset(0, -height * 0.3),
        width: width * 0.75,
        depth: width * 0.45,
        height: height * 0.5,
        leftColor: const Color(0xFF786242),
        rightColor: const Color(0xFFA88963),
        topColor: const Color(0xFFC7A77E),
      );
    } else {
      // Late Stage: Full building outline with roof timber rafters
      _drawIsoPrism(
        canvas,
        center: pos + Offset(0, -height * 0.45),
        width: width * 0.85,
        depth: width * 0.5,
        height: height * 0.75,
        leftColor: const Color(0xFF94A3B8).withValues(alpha: 0.6),
        rightColor: const Color(0xFFCBD5E1).withValues(alpha: 0.6),
        topColor: const Color(0xFFF1F5F9).withValues(alpha: 0.6),
      );
    }

    // 2. Realistic Isometric Timber Scaffolding Cage
    final woodPost = Paint()..color = const Color(0xFF854D27)..strokeWidth = 2.4;
    final woodCross = Paint()..color = const Color(0xFFA86838)..strokeWidth = 1.4;
    final plankPaint = Paint()..color = const Color(0xFFD4A373);

    final leftX = pos.dx - width / 2;
    final rightX = pos.dx + width / 2;
    final topY = pos.dy - height;
    final bottomY = pos.dy;

    // Upright Cedar Posts
    canvas.drawLine(Offset(leftX, bottomY), Offset(leftX, topY), woodPost);
    canvas.drawLine(Offset(rightX, bottomY), Offset(rightX, topY), woodPost);
    canvas.drawLine(Offset(pos.dx, bottomY + 3), Offset(pos.dx, topY + 3), woodPost);

    // Multi-tier Horizontal Ledgers & Walkway Planks
    final tiers = 3;
    for (int t = 1; t <= tiers; t++) {
      final tierY = bottomY - (height / (tiers + 1)) * t;

      // Walkway Planks
      canvas.drawRect(
        Rect.fromCenter(center: Offset(pos.dx, tierY), width: width + 6, height: 3.5),
        plankPaint,
      );

      // Diagonal Cross-bracing
      final prevTierY = bottomY - (height / (tiers + 1)) * (t - 1);
      canvas.drawLine(Offset(leftX, prevTierY), Offset(pos.dx, tierY), woodCross);
      canvas.drawLine(Offset(pos.dx, prevTierY), Offset(rightX, tierY), woodCross);
      canvas.drawLine(Offset(leftX, tierY), Offset(pos.dx, prevTierY), woodCross);
      canvas.drawLine(Offset(pos.dx, tierY), Offset(rightX, prevTierY), woodCross);
    }

    // 3. Semi-transparent Green Safety Mesh / Construction Tarp (Wind Billow)
    final billow = sin(globalTime * 3.0) * 2.5;
    final tarpPath = Path()
      ..moveTo(leftX + 2, bottomY - height * 0.75)
      ..quadraticBezierTo(pos.dx + billow, bottomY - height * 0.8, rightX - 2, bottomY - height * 0.75)
      ..lineTo(rightX - 2, bottomY - height * 0.25)
      ..quadraticBezierTo(pos.dx + billow, bottomY - height * 0.2, leftX + 2, bottomY - height * 0.25)
      ..close();

    canvas.drawPath(
      tarpPath,
      Paint()..color = AppColors.emeraldGreen.withValues(alpha: 0.35),
    );
    canvas.drawPath(
      tarpPath,
      Paint()
        ..color = AppColors.emeraldGreen.withValues(alpha: 0.7)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );

    // 4. Floating Sawdust / Sparks Particles
    for (int p = 0; p < 4; p++) {
      final pTime = globalTime * 4.0 + p * 1.5;
      final partX = pos.dx + sin(pTime) * (width * 0.4);
      final partY = topY + (pTime * 8.0) % (height * 0.8);
      canvas.drawCircle(
        Offset(partX, partY),
        1.2,
        Paint()..color = const Color(0xFFFDE047).withValues(alpha: 0.8),
      );
    }

    // 5. Animated Swinging Golden Hammer with Impact Sparks
    final hammerAngle = sin(globalTime * 8.0) * 0.45;
    final hammerPos = Offset(rightX + 4, topY + height * 0.35);

    canvas.save();
    canvas.translate(hammerPos.dx, hammerPos.dy);
    canvas.rotate(hammerAngle);

    // Hammer Handle
    canvas.drawLine(
      Offset.zero,
      const Offset(0, -12),
      Paint()..color = const Color(0xFF78350F)..strokeWidth = 2.0,
    );
    // Hammer Gold Head
    canvas.drawRect(
      Rect.fromCenter(center: const Offset(0, -13), width: 9, height: 5),
      Paint()..color = const Color(0xFFF59E0B),
    );

    // Spark stars on hit
    if (hammerAngle.abs() < 0.1) {
      canvas.drawCircle(const Offset(0, -13), 3.5, Paint()..color = Colors.white);
      canvas.drawCircle(const Offset(3, -15), 1.5, Paint()..color = const Color(0xFFFEF08A));
      canvas.drawCircle(const Offset(-3, -15), 1.5, Paint()..color = const Color(0xFFFEF08A));
    }
    canvas.restore();

    // 6. Sleek Glassmorphic Countdown HUD
    final hudWidth = 84.0;
    final hudHeight = 22.0;
    final hudRect = Rect.fromCenter(center: Offset(pos.dx, topY - 18), width: hudWidth, height: hudHeight);
    final rrect = RRect.fromRectAndRadius(hudRect, const Radius.circular(8));

    // Dark Glass Shadow & Background
    canvas.drawRRect(
      rrect.shift(const Offset(0, 3)),
      Paint()..color = Colors.black45..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
    );
    canvas.drawRRect(rrect, Paint()..color = const Color(0xFF0F172A).withValues(alpha: 0.94));
    canvas.drawRRect(
      rrect,
      Paint()
        ..color = AppColors.warmOchre
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    // Progress Bar Fill with Emerald Glow
    final fillRect = Rect.fromLTWH(hudRect.left + 3, hudRect.top + 3, (hudWidth - 6) * progress, hudHeight - 6);
    canvas.drawRRect(
      RRect.fromRectAndRadius(fillRect, const Radius.circular(5)),
      Paint()..color = AppColors.emeraldGreen,
    );

    final remaining = item.remainingDuration;
    final timeStr = remaining.inHours > 0
        ? '${remaining.inHours}s ${remaining.inMinutes % 60}d'
        : (remaining.inMinutes > 0 ? '${remaining.inMinutes}d ${remaining.inSeconds % 60}sn' : '${remaining.inSeconds}sn');

    final tp = TextPainter(
      text: TextSpan(
        text: '🔨 $timeStr',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 9.0,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.2,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(pos.dx - tp.width / 2, topY - 18 - tp.height / 2));
  }

  // -------------------------------------------------------------
  // 📐 2.5D ISOMETRIC PRISM HELPER (Left Face, Right Face, Top Face)
  // -------------------------------------------------------------

  void _drawIsoPrism(
    Canvas canvas, {
    required Offset center,
    required double width,
    required double depth,
    required double height,
    required Color leftColor,
    required Color rightColor,
    required Color topColor,
  }) {
    final halfW = width / 2;
    final halfD = depth / 2;

    // Top Face vertices
    final tTop = center + Offset(0, -height - halfD);
    final tRight = center + Offset(halfW, -height);
    final tBottom = center + Offset(0, -height + halfD);
    final tLeft = center + Offset(-halfW, -height);

    // Bottom vertices
    final bLeft = center + Offset(-halfW, 0);
    final bBottom = center + Offset(0, halfD);
    final bRight = center + Offset(halfW, 0);

    // 1. Left Shaded Face
    final leftFace = Path()
      ..moveTo(tLeft.dx, tLeft.dy)
      ..lineTo(tBottom.dx, tBottom.dy)
      ..lineTo(bBottom.dx, bBottom.dy)
      ..lineTo(bLeft.dx, bLeft.dy)
      ..close();
    canvas.drawPath(leftFace, Paint()..color = leftColor);

    // 2. Right Midtone Face
    final rightFace = Path()
      ..moveTo(tBottom.dx, tBottom.dy)
      ..lineTo(tRight.dx, tRight.dy)
      ..lineTo(bRight.dx, bRight.dy)
      ..lineTo(bBottom.dx, bBottom.dy)
      ..close();
    canvas.drawPath(rightFace, Paint()..color = rightColor);

    // 3. Top Highlight Face
    final topFace = Path()
      ..moveTo(tTop.dx, tTop.dy)
      ..lineTo(tRight.dx, tRight.dy)
      ..lineTo(tBottom.dx, tBottom.dy)
      ..lineTo(tLeft.dx, tLeft.dy)
      ..close();
    canvas.drawPath(topFace, Paint()..color = topColor);
  }

  // -------------------------------------------------------------
  // ☀️ LUMBER INC 3D DIRECTIONAL PROJECTED SHADOW PROJECTION
  // -------------------------------------------------------------

  void _drawProjectedShadow(
    Canvas canvas, {
    required Offset basePos,
    required double baseWidth,
    required double baseDepth,
    required double height,
  }) {
    // 45° Sun light vector creates realistic diagonal ground shadow
    final sDx = height * 0.40;
    final sDy = height * 0.20;

    final halfW = baseWidth * 0.5;
    final halfD = baseDepth * 0.5;

    final pLeft = basePos + Offset(-halfW, 0);
    final pTop = basePos + Offset(0, -halfD);
    final pRight = basePos + Offset(halfW, 0);
    final pBottom = basePos + Offset(0, halfD);

    // Tip vertices projected towards southeast along sun vector
    final tTop = pTop + Offset(sDx, sDy);
    final tRight = pRight + Offset(sDx, sDy);

    final shadowPath = Path()
      ..moveTo(pLeft.dx, pLeft.dy)
      ..lineTo(pTop.dx, pTop.dy)
      ..lineTo(tTop.dx, tTop.dy)
      ..lineTo(tRight.dx, tRight.dy)
      ..lineTo(pBottom.dx, pBottom.dy)
      ..close();

    canvas.drawPath(
      shadowPath,
      Paint()
        ..color = const Color(0xFF142416).withValues(alpha: 0.38)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5),
    );
  }

  // -------------------------------------------------------------
  // 🛒 ROADWAY TRANSPORT CART (Lumber Inc Wood / Stone Transporter)
  // -------------------------------------------------------------

  void _renderTransportCart(Canvas canvas, TransportCartEntity cart) {
    final gx = cart.currentChunkX * 20.0 + cart.currentWorldX;
    final gy = cart.currentChunkY * 20.0 + cart.currentWorldY;
    final pos = Offset(toScreenX(gx, gy), toScreenY(gx, gy));

    final dx = cart.toX - cart.fromX;
    final isFacingRight = dx >= 0;

    canvas.save();
    canvas.translate(pos.dx, pos.dy);
    final isoTilt = (cart.headingAngle - pi / 4) * 0.35;
    canvas.rotate(isoTilt.clamp(-0.4, 0.4));
    canvas.translate(-pos.dx, -pos.dy);

    // Projected ground shadow
    _drawProjectedShadow(
      canvas,
      basePos: pos + const Offset(0, 2),
      baseWidth: 20,
      baseDepth: 10,
      height: 8,
    );

    // 1. Wooden Wagon Chassis / Tray
    _drawIsoPrism(
      canvas,
      center: pos + const Offset(0, -4),
      width: 18,
      depth: 12,
      height: 6,
      leftColor: const Color(0xFF78350F),
      rightColor: const Color(0xFF92400E),
      topColor: const Color(0xFFB45309),
    );

    // 2. Cargo Stack inside cart
    if (cart.cargoType == 'timber') {
      final logPaint = Paint()..color = const Color(0xFFD97706);
      final logDark = Paint()..color = const Color(0xFF92400E);

      for (int i = 0; i < 3; i++) {
        final lY = pos.dy - 10 - i * 3.5;
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(pos.dx, lY), width: 14, height: 4.5),
            const Radius.circular(2.2),
          ),
          logPaint,
        );
        canvas.drawCircle(Offset(pos.dx + (isFacingRight ? 5 : -5), lY), 1.8, logDark);
      }
    } else {
      _drawIsoPrism(
        canvas,
        center: pos + const Offset(0, -10),
        width: 12,
        depth: 8,
        height: 6,
        leftColor: const Color(0xFF64748B),
        rightColor: const Color(0xFF94A3B8),
        topColor: const Color(0xFFCBD5E1),
      );
    }

    // 3. Rotating 3D Spoke Wheels
    final wheelRot = globalTime * 9.0;
    final wheelL = pos + const Offset(-7, 1);
    final wheelR = pos + const Offset(7, 1);

    for (final wPos in [wheelL, wheelR]) {
      canvas.drawCircle(wPos, 4.2, Paint()..color = const Color(0xFF451A03));
      canvas.drawCircle(
        wPos,
        3.2,
        Paint()
          ..color = const Color(0xFFF59E0B)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0,
      );
      final spX = cos(wheelRot) * 2.8;
      final spY = sin(wheelRot) * 2.8;
      canvas.drawLine(wPos - Offset(spX, spY), wPos + Offset(spX, spY), Paint()..color = const Color(0xFFF59E0B)..strokeWidth = 0.8);
      canvas.drawCircle(wPos, 1.2, Paint()..color = const Color(0xFFFEF08A));
    }

    // 4. Draft pole
    final poleEnd = isFacingRight ? pos + const Offset(10, -1) : pos + const Offset(-10, -1);
    canvas.drawLine(pos + const Offset(0, -2), poleEnd, Paint()..color = const Color(0xFF78350F)..strokeWidth = 1.8);

    canvas.restore();
  }

  // -------------------------------------------------------------
  // 🚶 ANIMATED LOW-POLY WORKER (Lumber Inc Style with Wheelbarrow)
  // -------------------------------------------------------------

  void _renderWorker(Canvas canvas, WorkerEntity worker) {
    final gx = worker.currentChunkX * 20.0 + worker.worldX;
    final gy = worker.currentChunkY * 20.0 + worker.worldY;
    final pos = Offset(toScreenX(gx, gy), toScreenY(gx, gy));

    final isWorking = worker.status == WorkerStatus.working;
    final workBounce = isWorking ? (sin(globalTime * 7.0) * 2.5).abs() : (sin(globalTime * 4.0) * 1.0).abs();
    final walkCycle = sin(globalTime * 10.0);

    // 1. Projected Worker Ground Shadow
    canvas.drawOval(
      Rect.fromCenter(center: pos + const Offset(2, 2), width: 12, height: 6),
      Paint()..color = const Color(0xFF142416).withValues(alpha: 0.38),
    );

    // 2. Animated Legs / Boots
    final legL = pos + Offset(-2 + walkCycle * 2.0, -3);
    final legR = pos + Offset(2 - walkCycle * 2.0, -3);
    canvas.drawRect(Rect.fromCenter(center: legL, width: 2.5, height: 5), Paint()..color = const Color(0xFF1E293B));
    canvas.drawRect(Rect.fromCenter(center: legR, width: 2.5, height: 5), Paint()..color = const Color(0xFF1E293B));

    // 3. Low-Poly Torso (Tunic & Belt)
    final tunicColor = worker.type == WorkerType.gardener
        ? AppColors.emeraldGreen
        : (worker.type == WorkerType.stoneMason ? const Color(0xFFD97706) : const Color(0xFF0284C7));

    final torsoRect = Rect.fromCenter(
      center: Offset(pos.dx, pos.dy - 10 - workBounce),
      width: 7.5,
      height: 10,
    );
    canvas.drawRRect(RRect.fromRectAndRadius(torsoRect, const Radius.circular(2)), Paint()..color = tunicColor);

    // Brown Leather Belt
    canvas.drawRect(
      Rect.fromCenter(center: Offset(pos.dx, pos.dy - 6 - workBounce), width: 8, height: 2),
      Paint()..color = const Color(0xFF451A03),
    );

    // 4. Low-Poly Head & Straw Hat / Fez
    final headCenter = Offset(pos.dx, pos.dy - 18 - workBounce);
    canvas.drawCircle(headCenter, 4.0, Paint()..color = const Color(0xFFFFDBAC)); // Skin tone

    if (worker.type == WorkerType.gardener) {
      // Straw Sunhat
      canvas.drawOval(Rect.fromCenter(center: headCenter + const Offset(0, -3), width: 14, height: 5), Paint()..color = const Color(0xFFFDE047));
      canvas.drawCircle(headCenter + const Offset(0, -4), 3.0, Paint()..color = const Color(0xFFEAB308));
    } else {
      // Ottoman Red Fez with golden tassel
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromCenter(center: headCenter + const Offset(0, -4), width: 6, height: 5), const Radius.circular(1.5)),
        Paint()..color = const Color(0xFF991B1B),
      );
      canvas.drawCircle(headCenter + const Offset(2, -6), 1.0, Paint()..color = const Color(0xFFF59E0B));
    }

    // 5. Tool / Wheelbarrow Animation
    if (isWorking) {
      // Animated Swinging Tool with wood/stone sparks
      final axeAngle = sin(globalTime * 8.0) * 0.6;
      final handPos = Offset(pos.dx + 4, pos.dy - 12 - workBounce);

      canvas.save();
      canvas.translate(handPos.dx, handPos.dy);
      canvas.rotate(axeAngle);

      canvas.drawLine(Offset.zero, const Offset(6, -10), Paint()..color = const Color(0xFF78350F)..strokeWidth = 1.8);
      canvas.drawRect(Rect.fromCenter(center: const Offset(7, -10), width: 5, height: 3), Paint()..color = const Color(0xFF94A3B8));

      canvas.restore();
    } else {
      // Wooden Wheelbarrow pushed forward
      final wbPos = pos + Offset(7, -3 - workBounce * 0.5);
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromCenter(center: wbPos + const Offset(3, -4), width: 9, height: 6), const Radius.circular(2)),
        Paint()..color = const Color(0xFF854D27),
      );
      canvas.drawCircle(wbPos + const Offset(7, -1), 2.5, Paint()..color = const Color(0xFF451A03));
      canvas.drawLine(pos + Offset(1, -7 - workBounce), wbPos, Paint()..color = const Color(0xFF78350F)..strokeWidth = 1.4);
    }
  }

  void _renderWitheringAlert(Canvas canvas, Offset pos) {
    final alertOffset = Offset(pos.dx, pos.dy - 44);
    final bounce = sin(globalTime * 4.0) * 3.0;

    canvas.drawCircle(alertOffset + Offset(0, bounce), 7, Paint()..color = const Color(0xFFEF4444));
    final tp = TextPainter(text: const TextSpan(text: '💧', style: TextStyle(fontSize: 8.5)), textDirection: TextDirection.ltr)..layout();
    tp.paint(canvas, alertOffset + Offset(-tp.width / 2, bounce - tp.height / 2));
  }

  void _renderPlacementPreview(Canvas canvas, int cx, int cy) {
    final p0 = Offset(toScreenX(cx * 20.0 + placementGridX, cy * 20.0 + placementGridY), toScreenY(cx * 20.0 + placementGridX, cy * 20.0 + placementGridY));
    final p1 = Offset(toScreenX(cx * 20.0 + placementGridX + placementItem!.sizeX, cy * 20.0 + placementGridY), toScreenY(cx * 20.0 + placementGridX + placementItem!.sizeX, cy * 20.0 + placementGridY));
    final p2 = Offset(toScreenX(cx * 20.0 + placementGridX + placementItem!.sizeX, cy * 20.0 + placementGridY + placementItem!.sizeY), toScreenY(cx * 20.0 + placementGridX + placementItem!.sizeX, cy * 20.0 + placementGridY + placementItem!.sizeY));
    final p3 = Offset(toScreenX(cx * 20.0 + placementGridX, cy * 20.0 + placementGridY + placementItem!.sizeY), toScreenY(cx * 20.0 + placementGridX, cy * 20.0 + placementGridY + placementItem!.sizeY));

    final path = Path()..moveTo(p0.dx, p0.dy)..lineTo(p1.dx, p1.dy)..lineTo(p2.dx, p2.dy)..lineTo(p3.dx, p3.dy)..close();
    canvas.drawPath(path, Paint()..color = canPlace ? Colors.greenAccent.withValues(alpha: 0.45) : Colors.redAccent.withValues(alpha: 0.45));
    canvas.drawPath(path, Paint()..color = canPlace ? Colors.greenAccent : Colors.redAccent..strokeWidth = 2.0..style = PaintingStyle.stroke);
  }

  void _renderLockBadge(Canvas canvas, MapChunk chunk) {
    final center = Offset(toScreenX(chunk.chunkX * 20.0 + 10, chunk.chunkY * 20.0 + 10), toScreenY(chunk.chunkX * 20.0 + 10, chunk.chunkY * 20.0 + 10));
    final badgeRect = Rect.fromCenter(center: center, width: 148, height: 48);
    final rrect = RRect.fromRectAndRadius(badgeRect, const Radius.circular(14));

    canvas.drawRRect(rrect.shift(const Offset(0, 3)), Paint()..color = Colors.black26..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4));
    canvas.drawRRect(rrect, Paint()..color = const Color(0xFF1E293B).withValues(alpha: 0.94));
    canvas.drawRRect(rrect, Paint()..color = AppColors.warmOchre.withValues(alpha: 0.85)..style = PaintingStyle.stroke..strokeWidth = 1.5);

    final tpTitle = TextPainter(
      text: TextSpan(text: '🔒 ${chunk.title}', style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.bold)),
      textDirection: TextDirection.ltr,
    )..layout();
    tpTitle.paint(canvas, Offset(center.dx - tpTitle.width / 2, center.dy - 17));

    final tpCost = TextPainter(
      text: TextSpan(text: '💰 ₺${chunk.unlockCost} • 📜 ${chunk.requiredPuzzleCount} Bulmaca', style: const TextStyle(color: AppColors.warmOchre, fontSize: 10.0, fontWeight: FontWeight.w600)),
      textDirection: TextDirection.ltr,
    )..layout();
    tpCost.paint(canvas, Offset(center.dx - tpCost.width / 2, center.dy + 3));
  }

  void _renderParticles(Canvas canvas) {
    for (final p in particles) {
      if (p.text != null) {
        final tp = TextPainter(
          text: TextSpan(
            text: p.text,
            style: TextStyle(
              color: p.color.withValues(alpha: (p.life / p.maxLife).clamp(0.0, 1.0)),
              fontSize: p.size * 3.0,
              fontWeight: FontWeight.bold,
              shadows: const [Shadow(color: Colors.black54, blurRadius: 4)],
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, Offset(p.position.dx - tp.width / 2, p.position.dy - tp.height / 2));
      } else {
        final alpha = (p.life / p.maxLife).clamp(0.0, 1.0);
        final paint = Paint()..color = p.color.withValues(alpha: alpha);
        canvas.drawCircle(p.position, p.size * (p.life / p.maxLife), paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant WorldMapPainter oldDelegate) => true;
}

class _RenderableEntity {
  final double sortY;
  final void Function(Canvas canvas) render;

  _RenderableEntity({required this.sortY, required this.render});
}
