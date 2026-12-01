import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

class TafseerSourceInfo {
  final String id;
  final String title;
  final String shortTitle;
  final String author;
  final String eraBadge;
  final String description;
  final String fileName;
  final String sizeLabel;
  final double approxMb;
  final bool isJsonEdition;
  final String? jsonEditionSlug;

  const TafseerSourceInfo({
    required this.id,
    required this.title,
    required this.shortTitle,
    required this.author,
    required this.eraBadge,
    required this.description,
    required this.fileName,
    required this.sizeLabel,
    required this.approxMb,
    this.isJsonEdition = false,
    this.jsonEditionSlug,
  });

  List<String> get downloadUrls {
    if (isJsonEdition && jsonEditionSlug != null) {
      return [
        'https://cdn.jsdelivr.net/gh/fawazahmed0/quran-api@1/editions/$jsonEditionSlug.min.json',
        'https://raw.githubusercontent.com/fawazahmed0/quran-api/1/editions/$jsonEditionSlug.min.json',
      ];
    }
    return [
      'https://raw.githubusercontent.com/mehmetfethioglu/zikirce-indir/e737923/tafsirs/$fileName',
      'https://raw.githubusercontent.com/mehmetfethioglu/zikirce-indir/main/tafsirs/$fileName?v=2',
      'https://mehmetfethioglu.github.io/zikirce-indir/tafsirs/$fileName?v=2',
    ];
  }
}

class TafseerEntryResult {
  final TafseerSourceInfo source;
  final int surahId;
  final int startVerse;
  final int endVerse;
  final String title;
  final String mealText;
  final String tefsirText;

  const TafseerEntryResult({
    required this.source,
    required this.surahId,
    required this.startVerse,
    required this.endVerse,
    required this.title,
    required this.mealText,
    required this.tefsirText,
  });

  bool get isVerseRange => endVerse > startVerse;
  String get rangeLabel =>
      isVerseRange ? '$startVerse-$endVerse. Âyetler' : '$startVerse. Âyet';
}

const List<TafseerSourceInfo> kTafseerAvailableSources = [
  TafseerSourceInfo(
    id: 'kuran_yolu',
    title: 'Kur\'ân Yolu Türkçe Meâl ve Tefsir',
    shortTitle: 'Kur\'ân Yolu (Diyanet)',
    author: 'Diyanet İşleri Başkanlığı Heyeti',
    eraBadge: 'Diyanet • 5 Cilt Tam Metin',
    description:
        'Prof. Dr. Hayrettin Karaman, Prof. Dr. Mustafa Çağrıcı, Prof. Dr. İ. Kâfi Dönmez ve Prof. Dr. Sadrettin Gümüş tarafından hazırlanan 5 ciltlik tam metin tefsir.',
    fileName: 'kuran_yolu.db.gz',
    sizeLabel: '2.5 MB',
    approxMb: 2.5,
  ),
  TafseerSourceInfo(
    id: 'envarut_tenzil',
    title: 'Envârü\'t-Tenzîl ve Esrârü\'t-Te\'vîl',
    shortTitle: 'Beyzâvî Tefsiri',
    author: 'Kâdı Nâsırüddîn el-Beyzâvî (v. 685/1286)',
    eraBadge: 'Klasik • Dirâyet & Belâgat',
    description:
        'Osmanlı medreselerinde asırlarca okutulan, âyetlerin dil inceliklerini ve kelâmî nüktelerini açıklayan klasik tefsir.',
    fileName: 'envarut_tenzil.db.gz',
    sizeLabel: '1.8 MB',
    approxMb: 1.8,
  ),
  TafseerSourceInfo(
    id: 'tevilatul_kuran',
    title: 'Te\'vîlâtü\'l-Kur\'ân',
    shortTitle: 'İmam Mâtürîdî',
    author: 'İmam Ebû Mansûr el-Mâtürîdî (v. 333/944)',
    eraBadge: 'Klasik • Ehl-i Sünnet Kelâmı',
    description:
        'Mâtürîdiyye kelâm mektebinin kurucusu İmam Mâtürîdî\'nin akıl ve nakil dengesini esas alan tam metin dirâyet tefsiri.',
    fileName: 'tevilatul_kuran.db.gz',
    sizeLabel: '5.5 MB',
    approxMb: 5.5,
  ),
  TafseerSourceInfo(
    id: 'el_kessaf',
    title: 'el-Keşşâf an Hakâikı\'t-Tenzîl',
    shortTitle: 'el-Keşşâf (Zemahşerî)',
    author: 'Cârullah ez-Zemahşerî (v. 538/1144)',
    eraBadge: 'Klasik • Dil & İ\'câz',
    description:
        'Kur\'ân-ı Kerîm\'in belâgatını, fesâhatini ve edebî نظم (nazım) inceliklerini ortaya koyan klasik dil ve üslup tefsiri.',
    fileName: 'el_kessaf.db.gz',
    sizeLabel: '3.5 MB',
    approxMb: 3.5,
  ),
  TafseerSourceInfo(
    id: 'mefatihul_gayb',
    title: 'Mefâtîhu\'l-Gayb (Tefsîr-i Kebîr)',
    shortTitle: 'Tefsîr-i Kebîr (Râzî)',
    author: 'Fahreddin er-Râzî (v. 606/1210)',
    eraBadge: 'Klasik • Hikmet & Tefekkür',
    description:
        'Âyetler arasındaki münasebetleri, kelâmî ve kevni meseleleri derinlikli başlıklar halinde tahlil eden ansiklopedik tefsir.',
    fileName: 'mefatihul_gayb.db.gz',
    sizeLabel: '10.0 MB',
    approxMb: 10.0,
  ),
];

class ActiveTafseerSourceNotifier extends StateNotifier<String> {
  static const _prefKey = 'kuran_active_tafseer_source';

  ActiveTafseerSourceNotifier() : super('kuran_yolu') {
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_prefKey);
    if (saved != null && saved.isNotEmpty) {
      state = saved;
    }
  }

  Future<void> setSource(String sourceId) async {
    state = sourceId;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefKey, sourceId);
  }
}

final activeTafseerSourceProvider =
    StateNotifierProvider<ActiveTafseerSourceNotifier, String>(
  (ref) => ActiveTafseerSourceNotifier(),
);
