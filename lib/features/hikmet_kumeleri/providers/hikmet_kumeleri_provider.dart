import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lugat/features/hikmet_kumeleri/data/sample_havzalar.dart';
import 'package:lugat/features/hikmet_kumeleri/domain/models/kinship_cluster_model.dart';

@immutable
class HikmetKumeleriState {
  final int currentHavzaIndex;
  final List<String> remainingWords;
  final List<String> selectedWords;
  final List<KinshipCluster> solvedClusters;
  final int mistakesCount;
  final bool isShaking;
  final List<String> shakingWords;
  final KinshipCluster? lastSolvedCluster;
  final String? hintMessage;
  final bool isCompleted;
  final IcazetnameModel? icazetname;
  final bool isSoundEnabled;
  final Set<String> completedHavzaIds;

  const HikmetKumeleriState({
    required this.currentHavzaIndex,
    required this.remainingWords,
    required this.selectedWords,
    required this.solvedClusters,
    required this.mistakesCount,
    this.isShaking = false,
    this.shakingWords = const [],
    this.lastSolvedCluster,
    this.hintMessage,
    this.isCompleted = false,
    this.icazetname,
    this.isSoundEnabled = true,
    this.completedHavzaIds = const {},
  });

  HavzaModel get currentHavza => SampleHavzalar.allHavzalar[currentHavzaIndex];

  bool get canSubmit => selectedWords.length == 4 && !isShaking;

  HikmetKumeleriState copyWith({
    int? currentHavzaIndex,
    List<String>? remainingWords,
    List<String>? selectedWords,
    List<KinshipCluster>? solvedClusters,
    int? mistakesCount,
    bool? isShaking,
    List<String>? shakingWords,
    KinshipCluster? lastSolvedCluster,
    String? hintMessage,
    bool clearHintMessage = false,
    bool? isCompleted,
    IcazetnameModel? icazetname,
    bool? isSoundEnabled,
    Set<String>? completedHavzaIds,
  }) {
    return HikmetKumeleriState(
      currentHavzaIndex: currentHavzaIndex ?? this.currentHavzaIndex,
      remainingWords: remainingWords ?? this.remainingWords,
      selectedWords: selectedWords ?? this.selectedWords,
      solvedClusters: solvedClusters ?? this.solvedClusters,
      mistakesCount: mistakesCount ?? this.mistakesCount,
      isShaking: isShaking ?? this.isShaking,
      shakingWords: shakingWords ?? this.shakingWords,
      lastSolvedCluster: lastSolvedCluster ?? this.lastSolvedCluster,
      hintMessage: clearHintMessage ? null : (hintMessage ?? this.hintMessage),
      isCompleted: isCompleted ?? this.isCompleted,
      icazetname: icazetname ?? this.icazetname,
      isSoundEnabled: isSoundEnabled ?? this.isSoundEnabled,
      completedHavzaIds: completedHavzaIds ?? this.completedHavzaIds,
    );
  }
}

class HikmetKumeleriNotifier extends StateNotifier<HikmetKumeleriState> {
  HikmetKumeleriNotifier()
      : super(
          HikmetKumeleriState(
            currentHavzaIndex: 0,
            remainingWords: SampleHavzalar.allHavzalar[0].allWordsShuffled,
            selectedWords: const [],
            solvedClusters: const [],
            mistakesCount: 0,
          ),
        );

  /// Kelime seç / kaldır (Maksimum 4)
  void toggleWordSelection(String word) {
    if (state.isShaking || state.isCompleted) return;

    final currentSelected = List<String>.from(state.selectedWords);
    if (currentSelected.contains(word)) {
      currentSelected.remove(word);
    } else {
      if (currentSelected.length < 4) {
        currentSelected.add(word);
      }
    }

    state = state.copyWith(
      selectedWords: currentSelected,
      clearHintMessage: true,
    );
  }

  /// Seçimi sıfırla
  void clearSelection() {
    if (state.isShaking) return;
    state = state.copyWith(
      selectedWords: const [],
      clearHintMessage: true,
    );
  }

  /// 4 kelimeyi doğrulamaya gönder
  Future<void> submitSelection() async {
    if (state.selectedWords.length != 4 || state.isShaking) return;

    final currentHavza = state.currentHavza;
    final unsolvedClusters = currentHavza.clusters
        .where((c) => !state.solvedClusters.any((sc) => sc.id == c.id))
        .toList();

    KinshipCluster? matchedCluster;
    for (final cluster in unsolvedClusters) {
      if (cluster.matchesSelection(state.selectedWords)) {
        matchedCluster = cluster;
        break;
      }
    }

    if (matchedCluster != null) {
      // ✅ BAŞARILI EŞLEŞME
      final newSolved = List<KinshipCluster>.from(state.solvedClusters)..add(matchedCluster);
      final newRemaining = List<String>.from(state.remainingWords)
        ..removeWhere((w) => matchedCluster!.words.contains(w));

      final isAllSolved = newSolved.length == currentHavza.clusters.length;
      IcazetnameModel? icazet;

      if (isAllSolved) {
        final isGold = state.mistakesCount == 0;
        final rank = isGold
            ? 'Hakîm (Altın Liyakat Mührü)'
            : (state.mistakesCount <= 2 ? 'Şârih' : (state.mistakesCount <= 4 ? 'Sahhaf' : 'Lügatşinas'));

        icazet = IcazetnameModel(
          havzaTitle: currentHavza.title,
          rankTitle: rank,
          isGoldMerit: isGold,
          completedDate: DateTime.now(),
          mistakesCount: state.mistakesCount,
          gatheredVerses: newSolved.map((c) => c.verse).toList(),
          gatheredAuthors: newSolved.map((c) => c.author).toList(),
        );
      }

      final completedIds = Set<String>.from(state.completedHavzaIds);
      if (isAllSolved) {
        completedIds.add(currentHavza.id);
      }

      state = state.copyWith(
        remainingWords: newRemaining,
        selectedWords: const [],
        solvedClusters: newSolved,
        lastSolvedCluster: matchedCluster,
        isCompleted: isAllSolved,
        icazetname: icazet,
        completedHavzaIds: completedIds,
        clearHintMessage: true,
      );
    } else {
      // ❌ HATALI EŞLEŞME (Mürekkep dağılması & Cezasız nazik uyarı)
      // 1. Semantik Yakınlık Denetimi: Acaba 3 kelime doğru bir kümeye ait mi?
      String? oneAwayHint;
      final selectedNormalized = state.selectedWords
          .map((w) => w.trim().toUpperCase())
          .toSet();

      for (final cluster in unsolvedClusters) {
        final clusterNormalized = cluster.words
            .map((w) => w.trim().toUpperCase())
            .toSet();
        final matchCount = selectedNormalized.intersection(clusterNormalized).length;

        if (matchCount == 3) {
          oneAwayHint = 'Zarif bir yakınlık! Kelimelerden üçü "${cluster.title}" ikliminde, lakin biri başka bir fermanın sözü...';
          break;
        }
      }

      final shakingList = List<String>.from(state.selectedWords);
      state = state.copyWith(
        mistakesCount: state.mistakesCount + 1,
        isShaking: true,
        shakingWords: shakingList,
        hintMessage: oneAwayHint ?? 'Bu kelimeler birbiriyle ünsiyet kuramadı; lügatin derinliklerine nazar kıl.',
      );

      await Future.delayed(const Duration(milliseconds: 700));

      state = state.copyWith(
        isShaking: false,
        shakingWords: const [],
        // Eğer 3 kelime doğruysa seçimleri koru; kullanıcı tek yanlış kelimeyi kolayca düzeltsin!
        selectedWords: oneAwayHint != null ? state.selectedWords : const [],
      );
    }
  }

  /// Şerh Fısıltısı (Zarif Edebi İpucu)
  void requestHint() {
    if (state.isCompleted) return;

    final unsolved = state.currentHavza.clusters
        .where((c) => !state.solvedClusters.any((sc) => sc.id == c.id))
        .toList();

    if (unsolved.isEmpty) return;

    final targetCluster = unsolved.first;
    state = state.copyWith(
      hintMessage: 'Şerh Fısıltısı: "${targetCluster.author}" ikliminde "${targetCluster.title}" bağına odaklan.',
    );
  }

  /// Havza Değiştir
  void switchHavza(int index) {
    if (index < 0 || index >= SampleHavzalar.allHavzalar.length) return;
    final newHavza = SampleHavzalar.allHavzalar[index];

    state = state.copyWith(
      currentHavzaIndex: index,
      remainingWords: newHavza.allWordsShuffled,
      selectedWords: const [],
      solvedClusters: const [],
      mistakesCount: 0,
      isCompleted: false,
      icazetname: null,
      clearHintMessage: true,
      lastSolvedCluster: null,
    );
  }

  /// Mevcut Havzayı Yeniden Oyna
  void replayCurrentHavza() {
    switchHavza(state.currentHavzaIndex);
  }

  /// Ses Aç/Kapat
  void toggleSound() {
    state = state.copyWith(isSoundEnabled: !state.isSoundEnabled);
  }
}

final hikmetKumeleriProvider =
    StateNotifierProvider<HikmetKumeleriNotifier, HikmetKumeleriState>((ref) {
  return HikmetKumeleriNotifier();
});
