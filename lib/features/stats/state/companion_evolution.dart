import 'package:flutter/foundation.dart';

import '../../../data/models/player_progress.dart';
import '../../progress/state/retention_engine.dart';

@immutable
class CompanionStage {
  const CompanionStage({
    required this.stageIndex,
    required this.title,
    required this.subtitle,
    required this.minWords,
    required this.nextStageWords,
    required this.nextStageTitle,
    required this.progressRatio,
    required this.wordsNeeded,
    required this.discoveredCount,
    required this.isLanternLit,
    required this.accessoryId,
  });

  final int stageIndex;
  final String title;
  final String subtitle;
  final int minWords;
  final int? nextStageWords;
  final String? nextStageTitle;
  final double progressRatio;
  final int wordsNeeded;
  final int discoveredCount;
  final bool isLanternLit;
  final String accessoryId;
}

/// Evaluates the 5-stage 2.5D companion evolution tree driven by discovered words.
abstract final class CompanionEvaluator {
  static CompanionStage evaluate(PlayerProgress progress, String todayKey) {
    final count = progress.discoveredWords.length;
    final lit = RetentionEngine.isLanternLitToday(progress, todayKey);
    final acc = progress.selectedCompanionAccessoryId;

    const stages = [
      (0, 'Mübtedî Talebe', 'İlk kelimeleriyle kandilini yakan yolcu', 25, 'Kâtip'),
      (25, 'Kâtip', 'Divit ve pirinç kandille mânâ arayan kâşif', 100, 'Edip'),
      (100, 'Edip', 'İşlemeli cübbesi ve süzülen sayfalarıyla üslup ehli', 300, 'Mütefekkir'),
      (300, 'Mütefekkir', 'Yıldız yörüngesi ve Hüdhüd eşliğinde derin tefekkür', 750, 'Allâme'),
    ];

    for (var i = 0; i < stages.length; i++) {
      final (minW, title, sub, nextW, nextTitle) = stages[i];
      if (count < nextW) {
        final span = nextW - minW;
        return CompanionStage(
          stageIndex: i + 1,
          title: title,
          subtitle: sub,
          minWords: minW,
          nextStageWords: nextW,
          nextStageTitle: nextTitle,
          progressRatio: ((count - minW) / span).clamp(0.0, 1.0),
          wordsNeeded: nextW - count,
          discoveredCount: count,
          isLanternLit: lit,
          accessoryId: acc,
        );
      }
    }

    return CompanionStage(
      stageIndex: 5,
      title: 'Allâme',
      subtitle: 'Kubbeli hikmet nişinde tam ışığa ulaşan bilge',
      minWords: 750,
      nextStageWords: null,
      nextStageTitle: null,
      progressRatio: 1.0,
      wordsNeeded: 0,
      discoveredCount: count,
      isLanternLit: lit,
      accessoryId: acc,
    );
  }
}
