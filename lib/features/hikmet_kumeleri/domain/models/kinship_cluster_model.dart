import 'package:flutter/material.dart';

/// Bir 'Hikmet Kümesi' (4 akraba kelimeden oluşan mânâ/kök ailesi)
@immutable
class KinshipCluster {
  final String id;
  final String title;              // Örn: "Vahdet & Tecelli"
  final String rootConcept;        // Örn: "V-H-D & C-L-Y (Birlik ve Görünme)"
  final String etymologyNote;      // Örn: "Tasavvufta Hakk'ın birliği ve kâinattaki yansımaları."
  final String verse;              // Örn: "Beni bende demen ben de değilem / Bir ben vardır bende benden içeri"
  final String author;             // Örn: "Yunus Emre"
  final Color accentColor;         // Küme çözüldüğünde açılan altın/lapis/zümrüt rengi
  final List<String> words;        // 4 adet akraba kelime

  const KinshipCluster({
    required this.id,
    required this.title,
    required this.rootConcept,
    required this.etymologyNote,
    required this.verse,
    required this.author,
    required this.accentColor,
    required this.words,
  });

  static String normalizeTurkish(String text) {
    return text
        .trim()
        .replaceAll('i', 'İ')
        .replaceAll('ı', 'I')
        .replaceAll('ç', 'Ç')
        .replaceAll('ğ', 'Ğ')
        .replaceAll('ö', 'Ö')
        .replaceAll('ş', 'Ş')
        .replaceAll('ü', 'Ü')
        .toUpperCase();
  }

  bool matchesSelection(List<String> selectedWords) {
    if (selectedWords.length != 4) return false;
    final setA = words.map(normalizeTurkish).toSet();
    final setB = selectedWords.map(normalizeTurkish).toSet();
    return setA.length == 4 && setA.containsAll(setB);
  }
}

/// Bağımsız bir Edebi/Felsefi Havza (4 küme = 16 kelime)
@immutable
class HavzaModel {
  final String id;
  final String title;              // Örn: "Tasavvuf & İrfan Havzası"
  final String subtitle;           // Örn: "Yunus Emre & Şeyh Gâlib İklimi"
  final String century;            // Örn: "13. - 18. Yüzyıl"
  final String motto;              // Örn: "İlim kendin bilmektir..."
  final String description;        // Havzanın kısa edebi özeti
  final List<KinshipCluster> clusters; // Tam 4 küme (16 kelime)

  const HavzaModel({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.century,
    required this.motto,
    required this.description,
    required this.clusters,
  });

  /// 16 kelimenin karıştırılmış listesi
  List<String> get allWordsShuffled {
    final all = <String>[];
    for (final cluster in clusters) {
      all.addAll(cluster.words);
    }
    all.shuffle();
    return all;
  }
}

/// Havza tamamlandığında hak edilen liyakat beratı
@immutable
class IcazetnameModel {
  final String havzaTitle;
  final String rankTitle;          // Tâlip, Lügatşinas, Sahhaf, Şârih, Hakîm
  final bool isGoldMerit;          // Sıfır hata ile çözüldüyse Altın Liyakat Mührü
  final DateTime completedDate;
  final int mistakesCount;
  final List<String> gatheredVerses;
  final List<String> gatheredAuthors;

  const IcazetnameModel({
    required this.havzaTitle,
    required this.rankTitle,
    required this.isGoldMerit,
    required this.completedDate,
    required this.mistakesCount,
    required this.gatheredVerses,
    required this.gatheredAuthors,
  });
}
