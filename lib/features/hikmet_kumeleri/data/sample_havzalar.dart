import 'package:lugat/core/constants/app_colors.dart';
import 'package:lugat/features/hikmet_kumeleri/domain/models/kinship_cluster_model.dart';


class SampleHavzalar {
  static final List<HavzaModel> allHavzalar = [
    // -------------------------------------------------------------
    // HAVZA 1: Tasavvuf & İrfan Havzası
    // -------------------------------------------------------------
    const HavzaModel(
      id: 'havza_tasavvuf',
      title: 'Tasavvuf & İrfan Havzası',
      subtitle: 'Yunus Emre & Şeyh Gâlib İklimi',
      century: '13. - 18. Yüzyıl',
      motto: 'İlim ilim bilmektir, ilim kendin bilmektir.',
      description: 'Gönül terbiyesi, nefsin tezkiyesi ve ilahi vuslat yolunda hakikat erlerinin terennüm ettiği kadim kelimat.',
      clusters: [
        KinshipCluster(
          id: 'tasavvuf_1',
          title: 'Varlık & Birlik Hâlleri',
          rootConcept: 'V-H-D & C-L-Y (Birlik, Tecelli ve Fenâ)',
          etymologyNote: 'Vahdet (birlik), Tecelli (görünme) ve Fenâ (yok oluş); Hakikat denizinde benliğin erimesidir.',
          verse: 'Beni bende demen ben de değilem,\nBir ben vardır bende benden içeri.',
          author: 'Yunus Emre',
          accentColor: AppColors.varakGold,
          words: ['VAHDET', 'TECELLİ', 'FENÂ', 'HAYRET'],
        ),
        KinshipCluster(
          id: 'tasavvuf_2',
          title: 'Gönül Teslimiyeti',
          rootConcept: 'V-K-L & R-Z-Y (Tevekkül ve Rıza)',
          etymologyNote: 'Tevekkül (vekil kılma) ve Rıza (hoşnut olma); kadere teslim olup kalbi sükûnete erdirmektir.',
          verse: 'Hak şerleri hayr eyler,\nZannetme ki gayr eyler,\nÂrif anı seyr eyler,\nMevlâ görelim neyler,\nNeylerse güzel eyler...',
          author: 'İbrahim Hakkı Erzurumî',
          accentColor: AppColors.seljukEmerald,
          words: ['TEVEKKÜL', 'RIZA', 'TESLİMİYET', 'İTİMAT'],
        ),
        KinshipCluster(
          id: 'tasavvuf_3',
          title: 'İlahi İştiyak & Güzellik',
          rootConcept: 'A-Ş-K & H-S-N (Aşk, Hüsn ve Cezbe)',
          etymologyNote: 'Hüsn (mutlak cemal) ile Aşk birbirinin aynasıdır; cezbe ile ruhu kendinden geçirir.',
          verse: 'Hoşça bak zâtına kim zübde-i âlemsin sen,\nMerdüm-i dîde-i ekvân olan âdemsin sen.',
          author: 'Şeyh Gâlib',
          accentColor: AppColors.crimsonInk,
          words: ['AŞK', 'HÜSN', 'CEZBE', 'ŞEVK'],
        ),
        KinshipCluster(
          id: 'tasavvuf_4',
          title: 'Dervişlik Şiarı',
          rootConcept: 'T-R-K & S-B-R (Terk ve Çile Yolculuğu)',
          etymologyNote: 'Dervişin hırkası dünyayı terk, keşkülü kanaat, çilesi ise nefsi kemale erdirme ocağıdır.',
          verse: 'Derman arardım derdime,\nDerdim bana derman imiş.\nBürhan arardım aslıma,\nAslım bana bürhan imiş.',
          author: 'Niyâzî-i Mısrî',
          accentColor: AppColors.lapisLazuli,
          words: ['DERVİŞ', 'HIRKA', 'KEŞKÜL', 'ÇİLE'],
        ),
      ],
    ),

    // -------------------------------------------------------------
    // HAVZA 2: Divan Şiiri & Zarafet İklimi
    // -------------------------------------------------------------
    const HavzaModel(
      id: 'havza_divan',
      title: 'Divan Şiiri & Zarafet İklimi',
      subtitle: 'Fuzûlî, Bâkî & Nedim Meclisi',
      century: '16. - 18. Yüzyıl',
      motto: 'Âvâzeyi bu âleme Dâvûd gibi sal...',
      description: 'Klasik Osmanlı şiirinin billurlaştırdığı zerafet, nükte, musiki ve ince hissiyat dünyası.',
      clusters: [
        KinshipCluster(
          id: 'divan_1',
          title: 'Ayrılık & Firkat Izdırabı',
          rootConcept: 'F-R-K & H-C-R (Firkat, Hicran ve Şeb-i Yeldâ)',
          etymologyNote: 'Hicran ve firkat (ayrılık acısı), âşığın gecelerini uzatır; en uzun geceye Şeb-i Yeldâ denir.',
          verse: 'Şeb-i yeldâyı müneccimle muvakkit ne bilir,\nMübtelâ-yı gama sor kim geceler kaç saat.',
          author: 'Sâbit',
          accentColor: AppColors.lapisLazuli,
          words: ['ŞEB-İ YELDÂ', 'MİHNET', 'HİCRAN', 'FİRKAT'],
        ),
        KinshipCluster(
          id: 'divan_2',
          title: 'Edebi Meclis & Zarafet',
          rootConcept: 'Ş-R-B & M-C-L-S (Bezm, Sâki ve Rindlik)',
          etymologyNote: 'Rind (dünyanın gösterişine aldanmayan bilge); bezm-i elest hatırasıyla kadehe bakar.',
          verse: 'Âvâzeyi bu âleme Dâvûd gibi sal,\nBâkî kalan bu kubbede bir hoş sadâ imiş.',
          author: 'Bâkî',
          accentColor: AppColors.varakGold,
          words: ['RİND', 'SÂKİ', 'BEZM', 'CÂM'],
        ),
        KinshipCluster(
          id: 'divan_3',
          title: 'Klasik Mazmunlar',
          rootConcept: 'V-R-D & B-L-B-L (Gül, Bülbül ve Hâr)',
          etymologyNote: 'Gül sevgilidir, bülbül feryat eden âşık; aralarındaki hâr (diken) ise aşılması gereken çiledir.',
          verse: 'Gül-i ruhsârına karşu gözümden kanlu akar su,\nHabîbüm fasl-ı güldür bu akar sular bulanmaz mı.',
          author: 'Fuzûlî',
          accentColor: AppColors.crimsonInk,
          words: ['GÜL', 'BÜLBÜL', 'HÂR', 'BAĞBAN'],
        ),
        KinshipCluster(
          id: 'divan_4',
          title: 'Ruhî Tasvir & Efsun',
          rootConcept: 'H-Y-L & F-S-N (Hayal, Efsun ve Melal)',
          etymologyNote: 'Tahayyül (zihinde canlandırma) ve Melal (tatlı hüzün); Nedimane nezafetin kelimeleridir.',
          verse: 'Haddeden geçmiş nezâket yâl ü bâl olmuş sana,\nBûy-i gül taktîr olunmuş nâzenîn ten olmuş sana.',
          author: 'Nedîm',
          accentColor: AppColors.terracottaAmber,
          words: ['TAHAYYÜL', 'EFSUN', 'MELAL', 'VAVEYLA'],
        ),
      ],
    ),

    // -------------------------------------------------------------
    // HAVZA 3: Cumhuriyet & Modern Tefekkür
    // -------------------------------------------------------------
    const HavzaModel(
      id: 'havza_modern',
      title: 'Cumhuriyet & Modern Tefekkür',
      subtitle: 'Tanpınar, Cemil Meriç & Sezai Karakoç',
      century: '20. Yüzyıl',
      motto: 'Kamus bir milletin hafızasıdır, şahsiyetidir.',
      description: 'Zamanın akışı, kayıp medeniyetin hüznü, kültür buhranı ve diriliş muştusuyla yoğrulan zihinler.',
      clusters: [
        KinshipCluster(
          id: 'modern_1',
          title: 'Zaman & Hafıza Derinliği',
          rootConcept: 'Z-M-N & H-F-Z (Zaman, Hafıza ve Sukût)',
          etymologyNote: 'Tanpınar’ın poetikası; yekpâre zamanın rüya ve sukût içinde kristalleşmesidir.',
          verse: 'Ne içindeyim zamanın,\nNe de büsbütün dışında;\nYekpâre, geniş bir anın,\nParçalanmaz akışında.',
          author: 'Ahmet Hamdi Tanpınar',
          accentColor: AppColors.lapisLazuli,
          words: ['SUKÛT', 'RÜYA', 'ZAMAN', 'HAFIZA'],
        ),
        KinshipCluster(
          id: 'modern_2',
          title: 'Kültür & Şahsiyet Buhranı',
          rootConcept: 'Ş-H-S & M-D-N (Şahsiyet ve Medeniyet)',
          etymologyNote: 'Cemil Meriç için kelime namustur; şahsiyet ve irfan, buhranı yenecek tek kaledir.',
          verse: 'Kamus bir milletin hafızasıdır, şahsiyetidir;\nkamusa uzanan el namusa uzanmıştır.',
          author: 'Cemil Meriç',
          accentColor: AppColors.terracottaAmber,
          words: ['ŞAHSİYET', 'MEDENİYET', 'İRFAN', 'BUHRAN'],
        ),
        KinshipCluster(
          id: 'modern_3',
          title: 'Diriliş Muştusu',
          rootConcept: 'B-A-S & S-B-H (Diriliş ve Seher)',
          etymologyNote: 'Sezai Karakoç’un lisanı; sürgündeki ruhun şebboy kokulu seherlerle dirilmesidir.',
          verse: 'Uzatma dünya sürgünümü benim,\nÜlkendeki kuşlardan ne haber vardır,\nAşktan da öte bir aşk vardır.',
          author: 'Sezai Karakoç',
          accentColor: AppColors.seljukEmerald,
          words: ['DİRİLİŞ', 'MONNA', 'ŞEBBOY', 'SEHER'],
        ),
        KinshipCluster(
          id: 'modern_4',
          title: 'Yürek İnceliği',
          rootConcept: 'K-L-B & S-B-T (Yürek, Menzil ve Sebat)',
          etymologyNote: 'Zarifoğlu’nun duyarlılığı; çilekeş yüreklerin incinmeden menzile yürümesidir.',
          verse: 'Bir incelik gösterin,\nincinmesin yürekler.',
          author: 'Cahit Zarifoğlu',
          accentColor: AppColors.varakGold,
          words: ['MENZİL', 'YÜREK', 'ÇİLE', 'SEBAT'],
        ),
      ],
    ),

    // -------------------------------------------------------------
    // HAVZA 4: Kadim Bozkır & Türkçe Kökler
    // -------------------------------------------------------------
    const HavzaModel(
      id: 'havza_bozkir',
      title: 'Kadim Bozkır & Öz Türkçe Kökler',
      subtitle: 'Kaşgarlı Mahmud & Orhun Kitabeleri',
      century: '8. - 11. Yüzyıl',
      motto: 'Erdem başı til... (Faziletin başı dildir)',
      description: 'Orhun vadisinden Kaşgar yaylalarına; Türkçe sözün saf, dinç ve bilge ilk nefesi.',
      clusters: [
        KinshipCluster(
          id: 'bozkir_1',
          title: 'Kadim Hükümranlık',
          rootConcept: 'Kut & Töre (Devlet ve Hukuk)',
          etymologyNote: 'Kut (ilahi lütuf), Töre (sarsılmaz yasa) ve İl (millet/vatan); bozkır devletinin sacayağıdır.',
          verse: 'Üze tengri basmasar, asra yir telinmeser,\nTürk budun ilingin törüngin kim artatı?',
          author: 'Bilge Kağan (Orhun Kitabeleri)',
          accentColor: AppColors.varakGold,
          words: ['KUT', 'TÖRE', 'İL', 'ÖTÜKEN'],
        ),
        KinshipCluster(
          id: 'bozkir_2',
          title: 'Bozkır Faziletleri',
          rootConcept: 'Bilig & Erdem (Bilgelik ve Yiğitlik)',
          etymologyNote: 'Alp yiğitliktir, Bilge akıldır; Erdem ise bunların dille ve ahlakla taçlanmasıdır.',
          verse: 'Erdem başı til, köngül başı til.\n(Faziletin ve gönlün başı dildir.)',
          author: 'Kaşgarlı Mahmud (Dîvânu Lugâti\'t-Türk)',
          accentColor: AppColors.seljukEmerald,
          words: ['BİLGE', 'ALP', 'ERDEM', 'YALVAÇ'],
        ),
        KinshipCluster(
          id: 'bozkir_3',
          title: 'Dede Korkut Meclisi',
          rootConcept: 'Yır & Toy (Kültür ve Meclis)',
          etymologyNote: 'Ozanın kopuzu, meclisin toyu ve yırları; milletin ortak hafızasını asırlara taşır.',
          verse: 'Gelimli gidimli dünya,\nSon ucu ölümlü dünya.',
          author: 'Dede Korkut',
          accentColor: AppColors.terracottaAmber,
          words: ['OZAN', 'KOPUZ', 'YIR', 'TOY'],
        ),
        KinshipCluster(
          id: 'bozkir_4',
          title: 'Gönül & Tabiat Hâlleri',
          rootConcept: 'Yaz & Sevük (Sevgi ve Umut)',
          etymologyNote: 'Yazguk (bahar esintisi) ve Sevük (sevgili); kadim Türkçenin saf duygularıdır.',
          verse: 'Yay kiter, küz kelir; ömür tez geçer.\n(Yaz gider, güz gelir; ömür tez tükenir.)',
          author: 'Uygur Yazmaları',
          accentColor: AppColors.lapisLazuli,
          words: ['YAZGUK', 'SEVÜK', 'ÖĞÜŞ', 'TINIK'],
        ),
      ],
    ),
  ];
}
