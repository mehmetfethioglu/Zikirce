import 'package:flutter/material.dart';

typedef GuideCategoryItem = ({
  String id,
  String emoji,
  String labelTr,
  String labelEn,
});

class GuideStepItem {
  final int id;
  final String categoryId;
  final String iconEmoji;
  final IconData iconData;
  final String titleTr;
  final String titleEn;
  final String summaryTr;
  final String summaryEn;
  final List<String> stepsTr;
  final List<String> stepsEn;
  final String proTipTr;
  final String proTipEn;
  final String actionLabelTr;
  final String actionLabelEn;
  final String route;
  final List<String> searchKeywords;

  const GuideStepItem({
    required this.id,
    required this.categoryId,
    required this.iconEmoji,
    required this.iconData,
    required this.titleTr,
    required this.titleEn,
    required this.summaryTr,
    required this.summaryEn,
    required this.stepsTr,
    required this.stepsEn,
    required this.proTipTr,
    required this.proTipEn,
    required this.actionLabelTr,
    required this.actionLabelEn,
    required this.route,
    required this.searchKeywords,
  });

  String title(bool isTr) => isTr ? titleTr : titleEn;
  String summary(bool isTr) => isTr ? summaryTr : summaryEn;
  List<String> steps(bool isTr) => isTr ? stepsTr : stepsEn;
  String proTip(bool isTr) => isTr ? proTipTr : proTipEn;
  String actionLabel(bool isTr) => isTr ? actionLabelTr : actionLabelEn;

  bool matchesQuery(String query) {
    if (query.trim().isEmpty) return true;
    final q = normalizeGuideSearch(query);
    final haystack = normalizeGuideSearch(
      '$titleTr $titleEn $summaryTr $summaryEn '
      '${stepsTr.join(' ')} ${stepsEn.join(' ')} '
      '$proTipTr $proTipEn ${searchKeywords.join(' ')}',
    );
    final tokens = q.split(' ').where((t) => t.isNotEmpty);
    return tokens.every((token) => haystack.contains(token));
  }
}

class ShowcaseCardItem {
  final String badgeTr;
  final String badgeEn;
  final String titleTr;
  final String titleEn;
  final String descTr;
  final String descEn;
  final List<String> pillsTr;
  final List<String> pillsEn;
  final String buttonTr;
  final String buttonEn;
  final String route;
  final IconData icon;
  final Color accentTint;
  final bool showTrackingPreview;

  const ShowcaseCardItem({
    required this.badgeTr,
    required this.badgeEn,
    required this.titleTr,
    required this.titleEn,
    required this.descTr,
    required this.descEn,
    required this.pillsTr,
    required this.pillsEn,
    required this.buttonTr,
    required this.buttonEn,
    required this.route,
    required this.icon,
    required this.accentTint,
    this.showTrackingPreview = false,
  });
}

class FaqGuideItem {
  final int id;
  final String questionTr;
  final String questionEn;
  final String answerTr;
  final String answerEn;
  final String actionLabelTr;
  final String actionLabelEn;
  final String actionKey;
  final IconData icon;

  const FaqGuideItem({
    required this.id,
    required this.questionTr,
    required this.questionEn,
    required this.answerTr,
    required this.answerEn,
    required this.actionLabelTr,
    required this.actionLabelEn,
    required this.actionKey,
    required this.icon,
  });

  bool matchesQuery(String query) {
    if (query.trim().isEmpty) return true;
    final q = normalizeGuideSearch(query);
    final haystack = normalizeGuideSearch(
      '$questionTr $questionEn $answerTr $answerEn $actionLabelTr $actionLabelEn',
    );
    final tokens = q.split(' ').where((t) => t.isNotEmpty);
    return tokens.every((token) => haystack.contains(token));
  }
}

String normalizeGuideSearch(String input) {
  return input
      .toLowerCase()
      .replaceAll('â', 'a')
      .replaceAll('î', 'i')
      .replaceAll('û', 'u')
      .replaceAll('ı', 'i')
      .replaceAll('İ', 'i')
      .replaceAll('ğ', 'g')
      .replaceAll('ü', 'u')
      .replaceAll('ş', 's')
      .replaceAll('ö', 'o')
      .replaceAll('ç', 'c')
      .replaceAll("'", '')
      .replaceAll('’', '');
}
