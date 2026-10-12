import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lugat/features/knowledge_tree/models/skill_node_model.dart';

class SkillTreeState {
  final int knowledgePoints; // KP balance
  final List<SkillNode> nodes;

  SkillTreeState({
    this.knowledgePoints = 450, // Initial KP bonus
    required this.nodes,
  });

  Set<String> get unlockedMascotIds {
    return nodes
        .where((n) => n.isUnlocked && n.mascotIdToUnlock != null)
        .map((n) => n.mascotIdToUnlock!)
        .toSet();
  }

  SkillTreeState copyWith({
    int? knowledgePoints,
    List<SkillNode>? nodes,
  }) {
    return SkillTreeState(
      knowledgePoints: knowledgePoints ?? this.knowledgePoints,
      nodes: nodes ?? this.nodes,
    );
  }
}

class SkillTreeNotifier extends StateNotifier<SkillTreeState> {
  SkillTreeNotifier()
      : super(SkillTreeState(
          nodes: [
            // Tarih & Felsefe Branch
            SkillNode(
              id: 'hist_1',
              title: 'Antik Felsefe Kökenleri',
              category: 'Tarih & Felsefe',
              description: 'İskenderiye ve Atina felsefe ekollerini kütüphaneye dahil eder.',
              costKP: 100,
              isUnlocked: true, // Unlocked initially
              mascotIdToUnlock: 'sokrates',
              buffDescription: '+%10 Kütüphane Gelir Artışı (Sokrates Buff)',
            ),
            SkillNode(
              id: 'hist_2',
              title: 'Mezopotamya Tabletleri',
              category: 'Tarih & Felsefe',
              description: 'Çivi yazısı kadim tabletler ile bilgi derinleşir.',
              costKP: 200,
              buffDescription: '+%5 Extra Altın Çarpanı',
            ),

            // Tıp & Sağlık Branch
            SkillNode(
              id: 'med_1',
              title: 'Şifahane ve Tıp İlimleri',
              category: 'Sağlık & Tıp',
              description: 'İbn-i Sina\'nın tıp kanunu öğretilerini kütüphaneye aktarır.',
              costKP: 150,
              mascotIdToUnlock: 'ibn_sina',
              buffDescription: 'İnşa Sürelerinde -%15 Hızlandırma (İbn-i Sina Buff)',
            ),
            SkillNode(
              id: 'med_2',
              title: 'Botanik & Farmakoloji',
              category: 'Sağlık & Tıp',
              description: 'Doğal şifalı bitkiler koleksiyonu açılır.',
              costKP: 250,
              buffDescription: '+10 Günlük Bonus Elmas',
            ),

            // Uzay & Fizik Branch
            SkillNode(
              id: 'phys_1',
              title: 'Kozmoloji & Görelilik',
              category: 'Uzay & Fizik',
              description: 'Albert Einstein\'ın evren tezleri kütüphaneye davet edilir.',
              costKP: 200,
              mascotIdToUnlock: 'einstein',
              buffDescription: '+%20 Odaklanma Puanı Bonusu (Einstein Buff)',
            ),
            SkillNode(
              id: 'phys_2',
              title: 'Kuantum Teorisi',
              category: 'Uzay & Fizik',
              description: 'Atom altı parçacıklar ve mikro evren araştırması.',
              costKP: 300,
              buffDescription: 'Pomodoro Ödül Çarpanı 2x',
            ),
          ],
        ));

  void addKP(int amount) {
    state = state.copyWith(knowledgePoints: state.knowledgePoints + amount);
  }

  bool unlockNode(String nodeId) {
    final index = state.nodes.indexWhere((n) => n.id == nodeId);
    if (index == -1) return false;

    final node = state.nodes[index];
    if (!node.isUnlocked && state.knowledgePoints >= node.costKP) {
      final updatedList = List<SkillNode>.from(state.nodes);
      updatedList[index] = node.copyWith(isUnlocked: true);

      state = state.copyWith(
        knowledgePoints: state.knowledgePoints - node.costKP,
        nodes: updatedList,
      );
      return true;
    }
    return false;
  }
}

final skillTreeProvider =
    StateNotifierProvider<SkillTreeNotifier, SkillTreeState>((ref) {
  return SkillTreeNotifier();
});
