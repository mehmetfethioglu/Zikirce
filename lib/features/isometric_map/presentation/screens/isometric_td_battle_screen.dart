import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lugat/core/services/audio_effects_service.dart';
import 'package:lugat/features/isometric_map/domain/models/mascot_tower_card_model.dart';
import 'package:lugat/features/isometric_map/game/isometric_td_game.dart';
import 'package:lugat/features/isometric_map/presentation/widgets/bilge_sandigi_modal.dart';
import 'package:lugat/features/isometric_map/presentation/widgets/hikmet_patlamasi_modal.dart';
import 'package:lugat/features/isometric_map/presentation/widgets/sentence_word_grid_widget.dart';
import 'package:lugat/features/isometric_map/providers/td_battle_provider.dart';

class IsometricTDBattleScreen extends ConsumerStatefulWidget {
  const IsometricTDBattleScreen({super.key});

  @override
  ConsumerState<IsometricTDBattleScreen> createState() => _IsometricTDBattleScreenState();
}

class _IsometricTDBattleScreenState extends ConsumerState<IsometricTDBattleScreen> {
  late IsometricTDGame _game;
  TowerSlot? _selectedSlot;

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
      },
      onWaveCleared: () {
        notifier.nextWave();
        AudioEffectsService.playBuildingUpgradeSound();
        if (ref.read(tdBattleProvider).isVictory) {
          _showVictoryDialog();
        } else {
          _game.startWave(ref.read(tdBattleProvider).waveIndex);
        }
      },
      onSlotTapped: (slot) {
        setState(() {
          _selectedSlot = slot;
        });
      },
    );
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
        state.activeLoreMeaning ?? 'Gerçek bilgi kütüphaneyi cahillikten korur.',
        state.activeLoreQuote ?? 'Sokrates: Sorgulanmamış yaşam yaşamaya değmez.',
      );

      showDialog(
        context: context,
        builder: (_) => HikmetPatlamasiModal(
          word: state.activeLoreWord ?? 'KADİM HİKMET',
          meaning: state.activeLoreMeaning ?? 'Gerçek bilgi kütüphaneyi cahillikten korur.',
          quote: state.activeLoreQuote ?? 'Sokrates: Sorgulanmamış yaşam yaşamaya değmez.',
          onClose: () {
            Navigator.of(context).pop();
            notifier.closeWisdomBurstModal();
          },
        ),
      );
    }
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
          Navigator.of(context).pop(); // close modal dialog
          ref.read(tdBattleProvider.notifier).resetBattle();
          if (Navigator.canPop(context)) {
            Navigator.of(context).pop(); // return to previous screen if pushed
          } else {
            _game.startWave(1); // restart new campaign run if root screen
          }
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(tdBattleProvider);
    final topPadding = MediaQuery.of(context).padding.top;

    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      body: Stack(
        children: [
          // 1. Main Flame 3D Game Canvas
          Positioned.fill(
            child: GameWidget(game: _game),
          ),

          // 2. Top HUD Bar (Base HP, Wave, Mana, Wisdom Burst)
          Positioned(
            top: topPadding + 8,
            left: 12,
            right: 12,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Back Button
                if (Navigator.canPop(context))
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
                    style: IconButton.styleFrom(
                      backgroundColor: const Color(0xFF1E293B).withValues(alpha: 0.8),
                    ),
                  ),

                // Base Health Bar
                Container(
                  width: 140,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E293B).withValues(alpha: 0.9),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFF334155)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('🏰 Kalp', style: TextStyle(color: Colors.white, fontSize: 11)),
                          Text('${state.baseHp.toInt()}/100', style: const TextStyle(color: Colors.redAccent, fontSize: 11, fontWeight: FontWeight.bold)),
                        ],
                      ),
                      const SizedBox(height: 4),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: (state.baseHp / state.maxBaseHp).clamp(0.0, 1.0),
                          backgroundColor: Colors.white12,
                          color: state.baseHp > 30 ? const Color(0xFF10B981) : Colors.redAccent,
                          minHeight: 6,
                        ),
                      ),
                    ],
                  ),
                ),

                // Wave Counter
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E293B).withValues(alpha: 0.9),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFF59E0B)),
                  ),
                  child: Text(
                    'DALGA ${state.waveIndex}/${state.totalWaves}',
                    style: const TextStyle(color: Color(0xFFF59E0B), fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                ),

                // Mana Count
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E293B).withValues(alpha: 0.9),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFF38BDF8)),
                  ),
                  child: Row(
                    children: [
                      const Text('⚡', style: TextStyle(fontSize: 14)),
                      const SizedBox(width: 4),
                      Text(
                        '${state.mana}',
                        style: const TextStyle(color: Color(0xFF38BDF8), fontSize: 14, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // 3. Wisdom Burst Ultimate Button
          Positioned(
            top: topPadding + 64,
            right: 16,
            child: GestureDetector(
              onTap: _triggerWisdomBurst,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: state.wisdomBurstCharge >= 1.0 ? const Color(0xFFF59E0B) : const Color(0xFF1E293B).withValues(alpha: 0.8),
                  border: Border.all(
                    color: state.wisdomBurstCharge >= 1.0 ? Colors.white : const Color(0xFF475569),
                    width: 2,
                  ),
                  boxShadow: state.wisdomBurstCharge >= 1.0
                      ? [
                          BoxShadow(
                            color: const Color(0xFFF59E0B).withValues(alpha: 0.6),
                            blurRadius: 16,
                            spreadRadius: 4,
                          ),
                        ]
                      : [],
                ),
                child: Column(
                  children: [
                    const Text('💥', style: TextStyle(fontSize: 24)),
                    const SizedBox(height: 2),
                    Text(
                      '${(state.wisdomBurstCharge * 100).toInt()}%',
                      style: TextStyle(
                        color: state.wisdomBurstCharge >= 1.0 ? Colors.black : Colors.white70,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // 4. Tower Selection / Build Bar Overlay
          if (_selectedSlot != null)
            Positioned(
              bottom: 350,
              left: 16,
              right: 16,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFF0F172A).withValues(alpha: 0.95),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFF3B82F6), width: 1.5),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'KULE SEÇ VE KÜTÜPHANEYE DİK 🏛️',
                      style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: state.towers.map((tower) {
                        final canAfford = state.mana >= tower.manaCost;
                        return GestureDetector(
                          onTap: () => _onTowerCardSelected(tower),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                            decoration: BoxDecoration(
                              color: canAfford ? tower.themeColor.withValues(alpha: 0.2) : Colors.black38,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: canAfford ? tower.themeColor : Colors.white24),
                            ),
                            child: Column(
                              children: [
                                Text(tower.iconSymbol, style: const TextStyle(fontSize: 22)),
                                const SizedBox(height: 2),
                                Text(tower.name, style: TextStyle(color: tower.themeColor, fontSize: 11, fontWeight: FontWeight.bold)),
                                Text('⚡${tower.manaCost}', style: TextStyle(color: canAfford ? const Color(0xFF38BDF8) : Colors.redAccent, fontSize: 10)),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
            ),

          // 5. Bottom 10x7 Grid & Sentence Board Puzzle Widget
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: SentenceWordGridWidget(
              onWordSolved: (word, meaning, quote) {
                ref.read(tdBattleProvider.notifier).onWordSolved(word, meaning, quote);
              },
            ),
          ),
        ],
      ),
    );
  }
}
