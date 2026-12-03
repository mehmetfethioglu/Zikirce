import 'package:flutter/foundation.dart';
import 'prayer_times_models.dart';

/// Tek bir namaz vakti dilimi için widget başlığında gösterilen kısa ayet meali veya hadis.
@immutable
class PrayerSlotReflection {
  final String slotKey;
  final String slotLabel;
  final String text;
  final String source;
  final bool isVerse;

  const PrayerSlotReflection({
    required this.slotKey,
    required this.slotLabel,
    required this.text,
    required this.source,
    required this.isVerse,
  });

  Map<String, dynamic> toJson() => {
        'slot': slotKey,
        'label': slotLabel,
        'text': text,
        'source': source,
        'isVerse': isVerse,
      };
}

typedef _ReflectionItem = ({
  String textTr,
  String sourceTr,
  String textEn,
  String sourceEn,
  bool isVerse,
});

/// Her vakit geçişinde otomatik değişen sahih ayet meali ve hadis havuzu (SSOT).
abstract final class WidgetPrayerReflectionCatalog {
  static const List<String> slotKeys = [
    'imsak',
    'gunes',
    'ogle',
    'ikindi',
    'aksam',
    'yatsi',
  ];

  static const List<String> _slotLabelsTr = [
    'İmsak',
    'Güneş',
    'Öğle',
    'İkindi',
    'Akşam',
    'Yatsı',
  ];

  static const List<String> _slotLabelsEn = [
    'Fajr',
    'Sunrise',
    'Dhuhr',
    'Asr',
    'Maghrib',
    'Isha',
  ];

  static const List<_ReflectionItem> _seasonalPool = [
    (
      textTr: 'Sahura kalkın, çünkü sahurda bereket vardır.',
      sourceTr: 'Buhârî, Savm 20',
      textEn: 'Take suhoor, for indeed there is blessing in suhoor.',
      sourceEn: 'Bukhari, Sawm 20',
      isVerse: false,
    ),
    (
      textTr: 'Allah\'ım! Recep ve Şaban\'ı bize mübarek kıl, bizi Ramazan\'a ulaştır.',
      sourceTr: 'Ahmed b. Hanbel',
      textEn: 'O Allah, bless Rajab and Sha\'ban for us and let us reach Ramadan.',
      sourceEn: 'Ahmad b. Hanbal',
      isVerse: false,
    ),
    (
      textTr: 'Ey iman edenler! Oruç sizden öncekilere yazıldığı gibi size de yazıldı.',
      sourceTr: 'Bakara, 183',
      textEn: 'O believers, fasting has been prescribed for you as before you.',
      sourceEn: 'Al-Baqarah, 183',
      isVerse: true,
    ),
    (
      textTr: 'Kim inanarak ve sevabını umarak Ramazan orucunu tutarsa günahları bağışlanır.',
      sourceTr: 'Buhârî, Îmân 28',
      textEn: 'Whoever fasts Ramadan out of faith and hope has past sins forgiven.',
      sourceEn: 'Bukhari, Iman 28',
      isVerse: false,
    ),
    (
      textTr: 'Oruçlunun iftar vaktinde yaptığı dua geri çevrilmez.',
      sourceTr: 'İbn Mâce, Sıyâm 48',
      textEn: 'The supplication of a fasting person at iftar is never rejected.',
      sourceEn: 'Ibn Majah, Siyam 48',
      isVerse: false,
    ),
    (
      textTr: 'Kullarım sana beni sorduklarında bil ki ben onlara çok yakınım.',
      sourceTr: 'Bakara, 186',
      textEn: 'When My servants ask about Me, indeed I am near.',
      sourceEn: 'Al-Baqarah, 186',
      isVerse: true,
    ),
    (
      textTr: 'Tan yerinin beyaz ipliği siyah iplikten seçilinceye kadar yiyin için.',
      sourceTr: 'Bakara, 187',
      textEn: 'Eat and drink until the white thread of dawn becomes distinct.',
      sourceEn: 'Al-Baqarah, 187',
      isVerse: true,
    ),
    (
      textTr: 'Sabah namazının iki rekât sünneti dünyadan ve içindekilerden hayırlıdır.',
      sourceTr: 'Müslim, Müsâfirîn 96',
      textEn: 'The two sunnah rak\'ahs before Fajr are better than this whole world.',
      sourceEn: 'Muslim, Musafirin 96',
      isVerse: false,
    ),
    (
      textTr: 'Şüphesiz güçlükle beraber bir kolaylık vardır.',
      sourceTr: 'İnşirah, 5',
      textEn: 'For indeed, with every hardship comes true ease.',
      sourceEn: 'Ash-Sharh, 5',
      isVerse: true,
    ),
    (
      textTr: 'Namazlara ve orta namaza devam edin; Allah\'a gönülden boyun eğin.',
      sourceTr: 'Bakara, 238',
      textEn: 'Guard strictly the prayers and stand before Allah with devotion.',
      sourceEn: 'Al-Baqarah, 238',
      isVerse: true,
    ),
    (
      textTr: 'Allah sabredenlerle beraberdir; sabır ve namazla yardım dileyin.',
      sourceTr: 'Bakara, 153',
      textEn: 'Seek help through patience and prayer; Allah is with the patient.',
      sourceEn: 'Al-Baqarah, 153',
      isVerse: true,
    ),
    (
      textTr: 'Kadir Gecesi bin aydan daha hayırlıdır; selâmet fecre kadar sürer.',
      sourceTr: 'Kadir, 3-5',
      textEn: 'The Night of Decree is better than a thousand months.',
      sourceEn: 'Al-Qadr, 3-5',
      isVerse: true,
    ),
    (
      textTr: 'Oruç bir kalkandır; oruçlu kimse kötü söz söylemesin.',
      sourceTr: 'Buhârî, Savm 9',
      textEn: 'Fasting is a shield; let the fasting person avoid harsh speech.',
      sourceEn: 'Bukhari, Sawm 9',
      isVerse: false,
    ),
    (
      textTr: 'Kalbini ve dilini koru; zira amellerin en hayırlısı devamlı olanıdır.',
      sourceTr: 'Müslim, Müsâfirîn 218',
      textEn: 'The most beloved deeds to Allah are those done consistently.',
      sourceEn: 'Muslim, Musafirin 218',
      isVerse: false,
    ),
    (
      textTr: 'Kalpler ancak Allah\'ı anmakla huzur bulur.',
      sourceTr: 'Ra\'d, 28',
      textEn: 'Unquestionably, in the remembrance of Allah do hearts find rest.',
      sourceEn: 'Ar-Ra\'d, 28',
      isVerse: true,
    ),
    (
      textTr: 'Rabbimiz! Bize dünyada da iyilik ver, ahirette de iyilik ver.',
      sourceTr: 'Bakara, 201',
      textEn: 'Our Lord, grant us good in this world and good in the Hereafter.',
      sourceEn: 'Al-Baqarah, 201',
      isVerse: true,
    ),
    (
      textTr: 'Bir hurma tanesiyle de olsa kendinizi ateşten koruyun.',
      sourceTr: 'Buhârî, Zekât 10',
      textEn: 'Shield yourself from the Fire, even with half a date in charity.',
      sourceEn: 'Bukhari, Zakat 10',
      isVerse: false,
    ),
    (
      textTr: 'Beni anın ki ben de sizi anayım; bana şükredin, nankörlük etmeyin.',
      sourceTr: 'Bakara, 152',
      textEn: 'So remember Me; I will remember you. Be grateful to Me.',
      sourceEn: 'Al-Baqarah, 152',
      isVerse: true,
    ),
  ];

  static const List<_ReflectionItem> _regularPool = [
    (
      textTr: 'Sabah namazının iki rekât sünneti dünyadan ve içindekilerden hayırlıdır.',
      sourceTr: 'Müslim, Müsâfirîn 96',
      textEn: 'The two sunnah rak\'ahs before Fajr are better than this whole world.',
      sourceEn: 'Muslim, Musafirin 96',
      isVerse: false,
    ),
    (
      textTr: 'Güneşin doğuşundan ve batışından önce Rabbini hamd ile tesbih et.',
      sourceTr: 'Tâhâ, 130',
      textEn: 'Exalt your Lord with praise before sunrise and before sunset.',
      sourceEn: 'Taha, 130',
      isVerse: true,
    ),
    (
      textTr: 'Şüphesiz güçlükle beraber bir kolaylık vardır.',
      sourceTr: 'İnşirah, 5',
      textEn: 'For indeed, with every hardship comes true ease.',
      sourceEn: 'Ash-Sharh, 5',
      isVerse: true,
    ),
    (
      textTr: 'Namazlara ve orta namaza devam edin; Allah\'a gönülden boyun eğin.',
      sourceTr: 'Bakara, 238',
      textEn: 'Guard strictly the prayers and stand before Allah with devotion.',
      sourceEn: 'Al-Baqarah, 238',
      isVerse: true,
    ),
    (
      textTr: 'Allah sabredenlerle beraberdir; sabır ve namazla yardım dileyin.',
      sourceTr: 'Bakara, 153',
      textEn: 'Seek help through patience and prayer; Allah is with the patient.',
      sourceEn: 'Al-Baqarah, 153',
      isVerse: true,
    ),
    (
      textTr: 'Kalpler ancak Allah\'ı anmakla huzur bulur.',
      sourceTr: 'Ra\'d, 28',
      textEn: 'Unquestionably, in the remembrance of Allah do hearts find rest.',
      sourceEn: 'Ar-Ra\'d, 28',
      isVerse: true,
    ),
    (
      textTr: 'Rabbimiz! Bize dünyada da iyilik ver, ahirette de iyilik ver.',
      sourceTr: 'Bakara, 201',
      textEn: 'Our Lord, grant us good in this world and good in the Hereafter.',
      sourceEn: 'Al-Baqarah, 201',
      isVerse: true,
    ),
    (
      textTr: 'Kulun Rabbine en yakın olduğu an secde anıdır; öyleyse duayı artırın.',
      sourceTr: 'Müslim, Salât 215',
      textEn: 'A servant is closest to his Lord in prostration, so pray abundantly.',
      sourceEn: 'Muslim, Salat 215',
      isVerse: false,
    ),
    (
      textTr: 'Beni anın ki ben de sizi anayım; bana şükredin.',
      sourceTr: 'Bakara, 152',
      textEn: 'So remember Me; I will remember you. Be grateful to Me.',
      sourceEn: 'Al-Baqarah, 152',
      isVerse: true,
    ),
    (
      textTr: 'Muhakkak ki namaz, hayâsızlıktan ve kötülükten alıkoyar.',
      sourceTr: 'Ankebût, 45',
      textEn: 'Indeed, prayer restrains from immorality and wrongdoing.',
      sourceEn: 'Al-Ankabut, 45',
      isVerse: true,
    ),
    (
      textTr: 'Amellerin Allah\'a en sevimli olanı, az da olsa devamlı olanıdır.',
      sourceTr: 'Buhârî, Rikâk 18',
      textEn: 'The most beloved deeds to Allah are those done consistently.',
      sourceEn: 'Bukhari, Riqaq 18',
      isVerse: false,
    ),
    (
      textTr: 'Karanlıkta mescitlere yürüyenleri kıyamette tam bir nurla müjdele.',
      sourceTr: 'Ebû Dâvûd, Salât 50',
      textEn: 'Give glad tidings of complete light to those walking to prayer.',
      sourceEn: 'Abu Dawud, Salat 50',
      isVerse: false,
    ),
  ];

  static int? _parseHhmmToMinutes(String raw) {
    final clean = raw.split(' ').first;
    final parts = clean.split(':');
    if (parts.length < 2) return null;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null) return null;
    return h * 60 + m;
  }

  /// Verilen saat ve vakit tablosuna göre aktif vakit slot indeksini (`0..5`) çözer.
  static int resolvePrayerSlotIndex(PrayerTimings timings, DateTime now) {
    final nowMin = now.hour * 60 + now.minute;
    final mins = <int?>[
      _parseHhmmToMinutes(timings.fajr),
      _parseHhmmToMinutes(timings.sunrise),
      _parseHhmmToMinutes(timings.dhuhr),
      _parseHhmmToMinutes(timings.asr),
      _parseHhmmToMinutes(timings.maghrib),
      _parseHhmmToMinutes(timings.isha),
    ];

    // İmsak öncesi gece dilimi bir önceki günün Yatsı slotundadır.
    int active = 5;
    for (int i = 0; i < mins.length; i++) {
      final m = mins[i];
      if (m != null && nowMin >= m) {
        active = i;
      }
    }
    return active;
  }

  static int _dayOfYear(DateTime d) {
    final start = DateTime(d.year, 1, 1);
    return d.difference(start).inDays + 1;
  }

  static PrayerSlotReflection reflectionForSlot({
    required int slotIndex,
    required DateTime date,
    required bool isTurkish,
    required bool isSeasonal,
  }) {
    final idx = slotIndex.clamp(0, slotKeys.length - 1);
    final pool = isSeasonal ? _seasonalPool : _regularPool;
    final itemIdx = ((_dayOfYear(date) * slotKeys.length) + idx) % pool.length;
    final item = pool[itemIdx];
    return PrayerSlotReflection(
      slotKey: slotKeys[idx],
      slotLabel: isTurkish ? _slotLabelsTr[idx] : _slotLabelsEn[idx],
      text: isTurkish ? item.textTr : item.textEn,
      source: isTurkish ? item.sourceTr : item.sourceEn,
      isVerse: item.isVerse,
    );
  }

  static PrayerSlotReflection currentReflection({
    required PrayerTimings timings,
    required DateTime now,
    required bool isTurkish,
    required bool isSeasonal,
  }) {
    final idx = resolvePrayerSlotIndex(timings, now);
    return reflectionForSlot(
      slotIndex: idx,
      date: now,
      isTurkish: isTurkish,
      isSeasonal: isSeasonal,
    );
  }

  static Map<String, dynamic> buildDailySlotReflections({
    required DateTime now,
    required bool isTurkish,
    required bool isSeasonal,
  }) {
    final y = now.year.toString().padLeft(4, '0');
    final m = now.month.toString().padLeft(2, '0');
    final d = now.day.toString().padLeft(2, '0');
    final slots = [
      for (int i = 0; i < slotKeys.length; i++)
        reflectionForSlot(
          slotIndex: i,
          date: now,
          isTurkish: isTurkish,
          isSeasonal: isSeasonal,
        ).toJson(),
    ];
    return {
      'date': '$y-$m-$d',
      'isSeasonal': isSeasonal,
      'slots': slots,
    };
  }
}
