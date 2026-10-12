import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lugat/features/isometric_map/domain/models/mascot_tower_card_model.dart';

class TDBattleState {
  final int mana;
  final double baseHp;
  final double maxBaseHp;
  final int waveIndex;
  final int totalWaves;
  final double wisdomBurstCharge; // 0.0 to 1.0
  final bool isWisdomBurstActive;
  final String? activeLoreWord;
  final String? activeLoreMeaning;
  final String? activeLoreQuote;
  final bool isBattleOver;
  final bool isVictory;
  final MascotTowerType? selectedTowerType;
  final List<MascotTowerCardModel> towers;
  final int learnedWordsCount;
  final int coinsEarned;

  const TDBattleState({
    this.mana = 120,
    this.baseHp = 100.0,
    this.maxBaseHp = 100.0,
    this.waveIndex = 1,
    this.totalWaves = 5,
    this.wisdomBurstCharge = 0.0,
    this.isWisdomBurstActive = false,
    this.activeLoreWord,
    this.activeLoreMeaning,
    this.activeLoreQuote,
    this.isBattleOver = false,
    this.isVictory = false,
    this.selectedTowerType,
    required this.towers,
    this.learnedWordsCount = 0,
    this.coinsEarned = 0,
  });

  TDBattleState copyWith({
    int? mana,
    double? baseHp,
    double? maxBaseHp,
    int? waveIndex,
    int? totalWaves,
    double? wisdomBurstCharge,
    bool? isWisdomBurstActive,
    String? activeLoreWord,
    String? activeLoreMeaning,
    String? activeLoreQuote,
    bool? isBattleOver,
    bool? isVictory,
    MascotTowerType? selectedTowerType,
    List<MascotTowerCardModel>? towers,
    int? learnedWordsCount,
    int? coinsEarned,
  }) {
    return TDBattleState(
      mana: mana ?? this.mana,
      baseHp: baseHp ?? this.baseHp,
      maxBaseHp: maxBaseHp ?? this.maxBaseHp,
      waveIndex: waveIndex ?? this.waveIndex,
      totalWaves: totalWaves ?? this.totalWaves,
      wisdomBurstCharge: wisdomBurstCharge ?? this.wisdomBurstCharge,
      isWisdomBurstActive: isWisdomBurstActive ?? this.isWisdomBurstActive,
      activeLoreWord: activeLoreWord ?? this.activeLoreWord,
      activeLoreMeaning: activeLoreMeaning ?? this.activeLoreMeaning,
      activeLoreQuote: activeLoreQuote ?? this.activeLoreQuote,
      isBattleOver: isBattleOver ?? this.isBattleOver,
      isVictory: isVictory ?? this.isVictory,
      selectedTowerType: selectedTowerType ?? this.selectedTowerType,
      towers: towers ?? this.towers,
      learnedWordsCount: learnedWordsCount ?? this.learnedWordsCount,
      coinsEarned: coinsEarned ?? this.coinsEarned,
    );
  }
}

class TDBattleNotifier extends StateNotifier<TDBattleState> {
  TDBattleNotifier()
      : super(TDBattleState(
          towers: MascotTowerCardModel.defaultTowers(),
        ));

  void selectTowerToBuild(MascotTowerType? type) {
    state = state.copyWith(selectedTowerType: type);
  }

  void addMana(int amount) {
    state = state.copyWith(mana: state.mana + amount);
  }

  bool spendMana(int amount) {
    if (state.mana >= amount) {
      state = state.copyWith(mana: state.mana - amount);
      return true;
    }
    return false;
  }

  void onWordSolved(String word, String meaning, String quote) {
    final wordLen = word.length;
    final manaEarned = wordLen * 12;
    final chargeEarned = wordLen * 0.15;

    final newCharge = (state.wisdomBurstCharge + chargeEarned).clamp(0.0, 1.0);

    state = state.copyWith(
      mana: state.mana + manaEarned,
      wisdomBurstCharge: newCharge,
      learnedWordsCount: state.learnedWordsCount + 1,
      coinsEarned: state.coinsEarned + wordLen * 5,
    );
  }

  bool triggerWisdomBurst(String word, String meaning, String quote) {
    if (state.wisdomBurstCharge >= 1.0) {
      state = state.copyWith(
        wisdomBurstCharge: 0.0,
        isWisdomBurstActive: true,
        activeLoreWord: word,
        activeLoreMeaning: meaning,
        activeLoreQuote: quote,
        mana: state.mana + 100, // Hikmet bonus mana
      );
      return true;
    }
    return false;
  }

  void closeWisdomBurstModal() {
    state = state.copyWith(isWisdomBurstActive: false);
  }

  void damageBase(double damage) {
    if (state.isBattleOver) return;
    final newHp = (state.baseHp - damage).clamp(0.0, state.maxBaseHp);
    if (newHp <= 0) {
      state = state.copyWith(
        baseHp: 0,
        isBattleOver: true,
        isVictory: false,
      );
    } else {
      state = state.copyWith(baseHp: newHp);
    }
  }

  void nextWave() {
    if (state.waveIndex >= state.totalWaves) {
      state = state.copyWith(
        isBattleOver: true,
        isVictory: true,
      );
    } else {
      state = state.copyWith(
        waveIndex: state.waveIndex + 1,
        mana: state.mana + 50, // Wave reward
      );
    }
  }

  void upgradeTowerCard(String towerId) {
    final updatedTowers = state.towers.map((t) {
      if (t.id == towerId && t.cardCount >= t.cardsNeededForNextLevel) {
        return t.copyWith(
          level: t.level + 1,
          cardCount: t.cardCount - t.cardsNeededForNextLevel,
          cardsNeededForNextLevel: t.cardsNeededForNextLevel + 5,
          damage: t.damage * 1.35,
          attackRange: t.attackRange * 1.1,
        );
      }
      return t;
    }).toList();

    state = state.copyWith(towers: updatedTowers);
  }

  void resetBattle() {
    state = TDBattleState(
      towers: state.towers,
    );
  }
}

final tdBattleProvider =
    StateNotifierProvider<TDBattleNotifier, TDBattleState>((ref) {
  return TDBattleNotifier();
});
