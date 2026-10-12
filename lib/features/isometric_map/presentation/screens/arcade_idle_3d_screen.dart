import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lugat/core/services/audio_effects_service.dart';
import 'package:lugat/features/home/presentation/widgets/hamburger_menu_button.dart';
import 'package:lugat/features/isometric_map/domain/models/mascot_tower_card_model.dart';
import 'package:lugat/features/isometric_map/game/isometric_td_game.dart';
import 'package:lugat/features/isometric_map/presentation/widgets/bilge_sandigi_modal.dart';
import 'package:lugat/features/isometric_map/presentation/widgets/character_upgrade_dialog.dart';
import 'package:lugat/features/isometric_map/presentation/widgets/dehliz_quote_modal.dart';
import 'package:lugat/features/isometric_map/presentation/widgets/hikmet_patlamasi_modal.dart';
import 'package:lugat/features/isometric_map/presentation/widgets/sentence_word_grid_widget.dart';
import 'package:lugat/features/isometric_map/presentation/widgets/turkey_map_selector.dart';
import 'package:lugat/features/isometric_map/providers/arcade_puzzle_provider.dart';
import 'package:lugat/features/isometric_map/providers/td_battle_provider.dart';


class ArcadeIdle3DScreen extends ConsumerStatefulWidget {
  const ArcadeIdle3DScreen({super.key});

  @override
  ConsumerState<ArcadeIdle3DScreen> createState() => _ArcadeIdle3DScreenState();
}

class _ArcadeIdle3DScreenState extends ConsumerState<ArcadeIdle3DScreen> {
  late IsometricTDGame _game;
  TowerSlot? _selectedSlot;
  bool _isWaveRunning = false;

  @override
  void initState() {
    super.initState();

    final notifier = ref.read(tdBattleProvider.notifier);

    _game = IsometricTDGame(
      onBaseDamaged: (damage) {
        notifier.damageBase(damage);
        AudioEffectsService.playTileSelectSound();
      },
      onEnemyKilled: (coins) {
        notifier.addMana(15);
        ref.read(arcadePuzzleProvider.notifier).addCoins(coins);
      },
      onWaveCleared: () {
        setState(() {
          _isWaveRunning = false;
        });
        notifier.nextWave();
        AudioEffectsService.playBuildingUpgradeSound();
        if (ref.read(tdBattleProvider).isVictory) {
          _showVictoryDialog();
        }
      },
      onSlotTapped: (slot) {
        setState(() {
          _selectedSlot = slot;
        });
      },
      onCoinsSpent: (coins) {
        ref.read(arcadePuzzleProvider.notifier).spendCoins(coins);
      },
    );
  }

  void _startNextWave() {
    final tdState = ref.read(tdBattleProvider);
    if (_game.isSpawningWave || _game.enemies.isNotEmpty) return;

    setState(() {
      _isWaveRunning = true;
    });
    _game.startWave(tdState.waveIndex);
    AudioEffectsService.playBuildingUpgradeSound();
  }

  void _onTowerCardSelected(MascotTowerCardModel towerCard) {
    final notifier = ref.read(tdBattleProvider.notifier);

    if (_selectedSlot != null) {
      if (_selectedSlot!.tower == null) {
        if (notifier.spendMana(towerCard.manaCost)) {
          _game.placeTower(_selectedSlot!, towerCard);
          AudioEffectsService.playBuildingUpgradeSound();
          setState(() {
            _selectedSlot = null;
          });
        } else {
          AudioEffectsService.playTileSelectSound();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Yetersiz Mana! Kelime çözerek Mana topla! ⚡'),
              duration: Duration(seconds: 1),
            ),
          );
        }
      }
    }
  }

  void _triggerWisdomBurst() {
    final state = ref.read(tdBattleProvider);
    final notifier = ref.read(tdBattleProvider.notifier);

    if (state.wisdomBurstCharge >= 1.0) {
      _game.triggerScreenClearUltimate();
      AudioEffectsService.playBuildingUpgradeSound();
      notifier.triggerWisdomBurst(
        state.activeLoreWord ?? 'KADİM HİKMET',
        state.activeLoreMeaning ?? 'Gerçek bilgi kütüphaneyi cehaletten korur.',
        state.activeLoreQuote ?? 'Sokrates: Sorgulanmamış yaşam yaşamaya değmez.',
      );

      showDialog(
        context: context,
        builder: (_) => HikmetPatlamasiModal(
          word: state.activeLoreWord ?? 'KADİM HİKMET',
          meaning: state.activeLoreMeaning ?? 'Gerçek bilgi kütüphaneyi cehaletten korur.',
          quote: state.activeLoreQuote ?? 'Sokrates: Sorgulanmamış yaşam yaşamaya değmez.',
          onClose: () {
            Navigator.of(context).pop();
            notifier.closeWisdomBurstModal();
          },
        ),
      );
    }
  }

  void _handleSentenceCompleted() {
    _game.triggerScreenClearUltimate();
    AudioEffectsService.playBuildingUpgradeSound();
    ref.read(tdBattleProvider.notifier).addMana(60);
    ref.read(arcadePuzzleProvider.notifier).addCoins(50);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Row(
          children: [
            Text('✨ ', style: TextStyle(fontSize: 20)),
            Expanded(
              child: Text(
                'Hikmet Fırtınası! Tüm alan temizlendi! 🌟',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        backgroundColor: const Color(0xFF0D9488),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  void _showVictoryDialog() {
    final state = ref.read(tdBattleProvider);
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => BilgeSandigiModal(
        coinsEarned: state.coinsEarned + 100,
        wordsLearned: state.learnedWordsCount,
        rewardedCards: state.towers.take(2).toList(),
        onClaim: () {
          Navigator.of(context).pop();
          ref.read(tdBattleProvider.notifier).resetBattle();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final puzzleState = ref.watch(arcadePuzzleProvider);
    final tdState = ref.watch(tdBattleProvider);
    final topPadding = MediaQuery.of(context).padding.top;
    final isFighting = _isWaveRunning || _game.isSpawningWave || _game.enemies.isNotEmpty;

    return Scaffold(
      backgroundColor: const Color(0xFF022C22),
      body: Column(
        children: [
          // 1. Top 3D Game Area (Expanded to use all available space)
          Expanded(
            child: Stack(
              children: [
                // Flame Game Canvas
                Positioned.fill(
                  child: ClipRect(
                    child: GameWidget(game: _game),
                  ),
                ),

                // Clean Minimalist Top HUD Bar (Single Row)
                _buildSleekTopHud(tdState, puzzleState, topPadding),

                // Floating Compact Action Buttons (Right Side)
                _buildFloatingSideActions(context, tdState, topPadding, isFighting),

                // Tower Selection Overlay (When Slot is tapped)
                if (_selectedSlot != null) _buildTowerSelectionOverlay(tdState),

                // Dehliz Quote Session Overlay
                if (puzzleState.inDehlizSession)
                  const Positioned.fill(
                    child: DehlizQuoteModal(),
                  ),
              ],
            ),
          ),

          // 2. Bottom Word Grid (Exact required height, zero overflow over nav bar)
          SentenceWordGridWidget(
            onWordSolved: (word, meaning, quote) {
              ref.read(tdBattleProvider.notifier).onWordSolved(word, meaning, quote);
              ref.read(arcadePuzzleProvider.notifier).addCoins(word.length * 5);
              _game.triggerWordSpellVolley(word.length);
            },
            onSentenceCompleted: _handleSentenceCompleted,
          ),
        ],
      ),
    );
  }

  // Single Minimalist Top HUD Bar (Pill design, no clutter)
  Widget _buildSleekTopHud(TDBattleState tdState, ArcadePuzzleState puzzleState, double topPadding) {
    return Positioned(
      top: topPadding + 4,
      left: 10,
      right: 10,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Left: Health & Resources Pill
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: const Color(0xFF0F172A).withValues(alpha: 0.9),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFF334155), width: 1.2),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('❤️ ', style: TextStyle(fontSize: 11)),
                Text(
                  '${tdState.baseHp.toInt()}',
                  style: TextStyle(
                    color: tdState.baseHp > 30 ? const Color(0xFF4ADE80) : const Color(0xFFF87171),
                    fontWeight: FontWeight.w900,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(width: 8),
                Text('⚡${tdState.mana}', style: const TextStyle(color: Color(0xFF38BDF8), fontWeight: FontWeight.w900, fontSize: 12)),
                const SizedBox(width: 6),
                Text('${puzzleState.stackedCoins}🪙', style: const TextStyle(color: Color(0xFFFFD700), fontWeight: FontWeight.w900, fontSize: 12)),
              ],
            ),
          ),

          // Center: Wave Badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFF59E0B), Color(0xFFD97706)],
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFFEF08A), width: 1.5),
            ),
            child: Text(
              'DALGA ${tdState.waveIndex}/${tdState.totalWaves}',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w900,
                fontSize: 11.5,
                shadows: [Shadow(color: Colors.black87, blurRadius: 2)],
              ),
            ),
          ),

          // Right: Hamburger Menu Icon
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: const Color(0xFF0F172A).withValues(alpha: 0.9),
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFFFFD700), width: 1.2),
            ),
            child: const HamburgerMenuButton(
              iconColor: Color(0xFFFFD700),
              iconSize: 18,
            ),
          ),
        ],
      ),
    );
  }

  // Floating Compact Side Actions (Clean Circular Buttons on Right Edge)
  Widget _buildFloatingSideActions(BuildContext context, TDBattleState tdState, double topPadding, bool isFighting) {
    return Positioned(
      top: topPadding + 46,
      right: 10,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          // 1. Dalga Başlat Compact Pill (If not fighting)
          if (!isFighting)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: GestureDetector(
                onTap: _startNextWave,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFFFD700), Color(0xFFF59E0B)],
                    ),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.white, width: 1.8),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFF59E0B).withValues(alpha: 0.7),
                        blurRadius: 12,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.play_arrow_rounded, color: Color(0xFF451A03), size: 18),
                      SizedBox(width: 4),
                      Text(
                        'DALGA BAŞLAT',
                        style: TextStyle(
                          color: Color(0xFF451A03),
                          fontWeight: FontWeight.w900,
                          fontSize: 11,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

          // 2. Row of Compact Round Icons (Bölgeler 🗺️, Geliştir ⚡, Wisdom Burst 💥)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Bölgeler Button
              _buildCircleActionButton(
                icon: Icons.map,
                color: const Color(0xFF0284C7),
                borderColor: const Color(0xFF7DD3FC),
                onTap: () {
                  showDialog(
                    context: context,
                    builder: (_) => const TurkeyMapSelectorDialog(),
                  );
                },
              ),

              const SizedBox(width: 8),

              // Geliştir Button
              _buildCircleActionButton(
                icon: Icons.bolt,
                color: const Color(0xFF7C3AED),
                borderColor: const Color(0xFFC084FC),
                onTap: () {
                  showDialog(
                    context: context,
                    builder: (_) => const CharacterUpgradeDialog(),
                  );
                },
              ),

              if (tdState.wisdomBurstCharge >= 1.0) ...[
                const SizedBox(width: 8),
                _buildCircleActionButton(
                  icon: Icons.auto_awesome,
                  color: const Color(0xFFF59E0B),
                  borderColor: const Color(0xFFFEF08A),
                  isGlowing: true,
                  onTap: _triggerWisdomBurst,
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCircleActionButton({
    required IconData icon,
    required Color color,
    required Color borderColor,
    required VoidCallback onTap,
    bool isGlowing = false,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(9),
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(color: borderColor, width: 1.5),
          boxShadow: isGlowing
              ? [
                  BoxShadow(
                    color: color.withValues(alpha: 0.7),
                    blurRadius: 12,
                    spreadRadius: 2,
                  ),
                ]
              : [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.4),
                    blurRadius: 6,
                  ),
                ],
        ),
        child: Icon(icon, color: Colors.white, size: 16),
      ),
    );
  }

  Widget _buildTowerSelectionOverlay(TDBattleState tdState) {
    return Positioned(
      bottom: 12,
      left: 10,
      right: 10,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF1E293B), Color(0xFF0F172A)],
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFFFD700), width: 1.8),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.75),
              blurRadius: 16,
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  '🏛️ Kule Seç & İnşa Et',
                  style: TextStyle(
                    color: Color(0xFFFFD700),
                    fontWeight: FontWeight.w900,
                    fontSize: 11.5,
                  ),
                ),
                GestureDetector(
                  onTap: () {
                    setState(() {
                      _selectedSlot = null;
                    });
                  },
                  child: const Icon(Icons.close, color: Colors.white70, size: 16),
                ),
              ],
            ),
            const SizedBox(height: 6),
            SizedBox(
              height: 58,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: tdState.towers.length,
                separatorBuilder: (context, index) => const SizedBox(width: 8),
                itemBuilder: (context, idx) {
                  final tower = tdState.towers[idx];
                  final canAfford = tdState.mana >= tower.manaCost;

                  return GestureDetector(
                    onTap: () => _onTowerCardSelected(tower),
                    child: Container(
                      width: 84,
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: canAfford ? tower.themeColor.withValues(alpha: 0.25) : Colors.white10,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: canAfford ? tower.themeColor : Colors.white24,
                          width: 1.4,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(tower.iconSymbol, style: const TextStyle(fontSize: 15)),
                              const SizedBox(width: 3),
                              Expanded(
                                child: Text(
                                  tower.name,
                                  style: const TextStyle(color: Colors.white, fontSize: 9.5, fontWeight: FontWeight.bold),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '⚡${tower.manaCost}',
                            style: TextStyle(
                              color: canAfford ? const Color(0xFF38BDF8) : Colors.redAccent,
                              fontSize: 9.5,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
