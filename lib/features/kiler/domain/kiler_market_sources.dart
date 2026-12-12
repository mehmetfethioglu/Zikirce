import 'kiler_catalog.dart';

/// Unbarcoded shopping source channels common in Türkiye's daily grocery flow.
enum UnbarcodedSourceChannel {
  manavPazar('Manav & Pazar', '🥬', 'Taze sebze, meyve ve yeşillik', 'Manav / Pazar'),
  kasapKoy('Kasap & Köy', '🥩', 'Kıyma, kuşbaşı, kuzu, tavuk, köy yumurtası', 'Kasap / Köy'),
  balikci('Balıkçı', '🐟', 'Hamsi, somon, levrek ve taze deniz balıkları', 'Balıkçı'),
  aktarEvYapimi('Aktar & Ev Yapımı', '🌶️', 'Ev salçası, isot, tarhana, erişte ve bakliyat', 'Aktar / Ev Yapımı'),
  mandiraKahvalti('Mandıra & Süt', '🧀', 'Köy peyniri, yoğurt, tereyağı, zeytin, bal', 'Mandıra'),
  temelEvPaketi('Her Evde Olanlar', '🏡', 'Ev kilerindeki temel demirbaşları hızlıca seçin', 'Ev Kileri');

  final String label;
  final String emoji;
  final String subtitle;
  final String defaultBrand;

  const UnbarcodedSourceChannel(
    this.label,
    this.emoji,
    this.subtitle,
    this.defaultBrand,
  );
}

/// OCP registry mapping unbarcoded source channels to curated ingredient templates.
class MarketSourceRegistry {
  static const List<String> starterHomeTags = [
    'sogan',
    'sarimsak',
    'patates',
    'domates',
    'biber',
    'yumurta',
    'yogurt',
    'peynir',
    'tereyagi',
    'zeytinyagi',
    'salca',
    'sumak_isot',
    'un',
    'pirinc',
    'bulgur',
    'kirmizi_mercimek',
  ];

  static const Map<UnbarcodedSourceChannel, List<String>> _channelTagMap = {
    UnbarcodedSourceChannel.manavPazar: [
      'domates',
      'biber',
      'sogan',
      'yesil_sogan',
      'sarimsak',
      'patates',
      'patlican',
      'kabak',
      'havuc',
      'ispanak',
      'mantar',
      'salatalik',
      'limon',
      'maydanoz',
      'dereotu',
      'taze_nane',
      'roka_tere',
      'marul',
      'semizotu',
      'pirasa',
      'karnabahar',
      'kereviz',
      'balkabagi',
      'taze_fasulye',
      'bezelye',
      'brokoli',
      'enginar',
      'karalahana',
      'bamya',
      'elma',
      'muz',
      'avokado',
      'portakal',
      'hurma',
    ],
    UnbarcodedSourceChannel.kasapKoy: [
      'kiyma',
      'kusbasi_et',
      'kuzu_eti',
      'tavuk',
      'hindi',
      'yumurta',
      'sucuk',
    ],
    UnbarcodedSourceChannel.balikci: [
      'hamsi',
      'balik',
      'ton_baligi',
      'limon',
      'yesil_sogan',
      'roka_tere',
    ],
    UnbarcodedSourceChannel.aktarEvYapimi: [
      'salca',
      'sumak_isot',
      'tarhana',
      'eriste',
      'kirmizi_mercimek',
      'yesil_mercimek',
      'nohut',
      'kuru_fasulye',
      'barbunya',
      'bulgur',
      'ince_bulgur',
      'pirinc',
      'asurelik_bugday',
      'karabugday',
      'un',
      'tam_bugday_unu',
      'misir_unu',
      'yulaf',
      'makarna',
      'chia',
      'tahin',
      'pekmez',
      'bal',
      'ceviz',
      'incir_kayisi',
      'nar_eksisi',
      'zeytinyagi',
      'aycicek_yagi',
      'asmalik_yaprak',
      'kakao',
    ],
    UnbarcodedSourceChannel.mandiraKahvalti: [
      'peynir',
      'kasar',
      'lor_peyniri',
      'yogurt',
      'sut',
      'kefir',
      'tereyagi',
      'krema',
      'zeytin',
      'bal',
      'pekmez',
      'tahin',
      'yufka',
      'yumurta',
    ],
    UnbarcodedSourceChannel.temelEvPaketi: starterHomeTags,
  };

  static List<QuickIngredientTemplate> templatesForChannel(
    UnbarcodedSourceChannel channel,
  ) {
    final tags = _channelTagMap[channel] ?? const [];
    final List<QuickIngredientTemplate> list = [];
    for (final tag in tags) {
      final tpl = QuickIngredientCatalog.findByTag(tag);
      if (tpl != null) list.add(tpl);
    }
    return list;
  }

  static List<QuickIngredientTemplate> starterHomeTemplates() =>
      templatesForChannel(UnbarcodedSourceChannel.temelEvPaketi);
}
