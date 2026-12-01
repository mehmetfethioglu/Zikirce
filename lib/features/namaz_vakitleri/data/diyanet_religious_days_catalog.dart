import 'diyanet_occasion_templates.dart';

export 'diyanet_occasion_templates.dart';

class DiyanetDateRecord {
  final String kindId;
  final DateTime date;
  final String hijriLabelTr;
  final String hijriLabelEn;

  const DiyanetDateRecord({
    required this.kindId,
    required this.date,
    required this.hijriLabelTr,
    required this.hijriLabelEn,
  });
}

/// 2025–2030 Diyanet İşleri Başkanlığı resmi dini günler tablosu (SSOT).
abstract final class DiyanetReligiousDaysCatalog {
  static const Map<String, OccasionTemplate> templates =
      DiyanetOccasionTemplates.templates;

  static final Map<int, List<DiyanetDateRecord>> officialYearRecords = {
    2025: [
      DiyanetDateRecord(kindId: 'uc_aylar', date: DateTime(2025, 1, 1), hijriLabelTr: '1 Recep 1446', hijriLabelEn: '1 Rajab 1446'),
      DiyanetDateRecord(kindId: 'regaip', date: DateTime(2025, 1, 2), hijriLabelTr: '2 Recep 1446', hijriLabelEn: '2 Rajab 1446'),
      DiyanetDateRecord(kindId: 'mirac', date: DateTime(2025, 1, 26), hijriLabelTr: '26 Recep 1446', hijriLabelEn: '26 Rajab 1446'),
      DiyanetDateRecord(kindId: 'berat', date: DateTime(2025, 2, 13), hijriLabelTr: '14 Şaban 1446', hijriLabelEn: '14 Sha\'ban 1446'),
      DiyanetDateRecord(kindId: 'ramazan_start', date: DateTime(2025, 3, 1), hijriLabelTr: '1 Ramazan 1446', hijriLabelEn: '1 Ramadan 1446'),
      DiyanetDateRecord(kindId: 'kadir', date: DateTime(2025, 3, 26), hijriLabelTr: '26 Ramazan 1446', hijriLabelEn: '26 Ramadan 1446'),
      DiyanetDateRecord(kindId: 'ramazan_arefe', date: DateTime(2025, 3, 29), hijriLabelTr: '29 Ramazan 1446', hijriLabelEn: '29 Ramadan 1446'),
      DiyanetDateRecord(kindId: 'ramazan_bayrami', date: DateTime(2025, 3, 30), hijriLabelTr: '1 Şevval 1446', hijriLabelEn: '1 Shawwal 1446'),
      DiyanetDateRecord(kindId: 'kurban_arefe', date: DateTime(2025, 6, 5), hijriLabelTr: '9 Zilhicce 1446', hijriLabelEn: '9 Dhu al-Hijjah 1446'),
      DiyanetDateRecord(kindId: 'kurban_bayrami', date: DateTime(2025, 6, 6), hijriLabelTr: '10 Zilhicce 1446', hijriLabelEn: '10 Dhu al-Hijjah 1446'),
      DiyanetDateRecord(kindId: 'hicri_yilbasi', date: DateTime(2025, 6, 26), hijriLabelTr: '1 Muharrem 1447', hijriLabelEn: '1 Muharram 1447'),
      DiyanetDateRecord(kindId: 'asure', date: DateTime(2025, 7, 5), hijriLabelTr: '10 Muharrem 1447', hijriLabelEn: '10 Muharram 1447'),
      DiyanetDateRecord(kindId: 'mevlid', date: DateTime(2025, 9, 3), hijriLabelTr: '11 Rebiülevvel 1447', hijriLabelEn: '11 Rabi\' al-Awwal 1447'),
      DiyanetDateRecord(kindId: 'uc_aylar', date: DateTime(2025, 12, 21), hijriLabelTr: '1 Recep 1447', hijriLabelEn: '1 Rajab 1447'),
      DiyanetDateRecord(kindId: 'regaip', date: DateTime(2025, 12, 25), hijriLabelTr: '5 Recep 1447', hijriLabelEn: '5 Rajab 1447'),
    ],
    2026: [
      DiyanetDateRecord(kindId: 'mirac', date: DateTime(2026, 1, 15), hijriLabelTr: '26 Recep 1447', hijriLabelEn: '26 Rajab 1447'),
      DiyanetDateRecord(kindId: 'berat', date: DateTime(2026, 2, 2), hijriLabelTr: '14 Şaban 1447', hijriLabelEn: '14 Sha\'ban 1447'),
      DiyanetDateRecord(kindId: 'ramazan_start', date: DateTime(2026, 2, 19), hijriLabelTr: '1 Ramazan 1447', hijriLabelEn: '1 Ramadan 1447'),
      DiyanetDateRecord(kindId: 'kadir', date: DateTime(2026, 3, 16), hijriLabelTr: '26 Ramazan 1447', hijriLabelEn: '26 Ramadan 1447'),
      DiyanetDateRecord(kindId: 'ramazan_arefe', date: DateTime(2026, 3, 19), hijriLabelTr: '29 Ramazan 1447', hijriLabelEn: '29 Ramadan 1447'),
      DiyanetDateRecord(kindId: 'ramazan_bayrami', date: DateTime(2026, 3, 20), hijriLabelTr: '1 Şevval 1447', hijriLabelEn: '1 Shawwal 1447'),
      DiyanetDateRecord(kindId: 'kurban_arefe', date: DateTime(2026, 5, 26), hijriLabelTr: '9 Zilhicce 1447', hijriLabelEn: '9 Dhu al-Hijjah 1447'),
      DiyanetDateRecord(kindId: 'kurban_bayrami', date: DateTime(2026, 5, 27), hijriLabelTr: '10 Zilhicce 1447', hijriLabelEn: '10 Dhu al-Hijjah 1447'),
      DiyanetDateRecord(kindId: 'hicri_yilbasi', date: DateTime(2026, 6, 16), hijriLabelTr: '1 Muharrem 1448', hijriLabelEn: '1 Muharram 1448'),
      DiyanetDateRecord(kindId: 'asure', date: DateTime(2026, 6, 25), hijriLabelTr: '10 Muharrem 1448', hijriLabelEn: '10 Muharram 1448'),
      DiyanetDateRecord(kindId: 'mevlid', date: DateTime(2026, 8, 24), hijriLabelTr: '12 Rebiülevvel 1448', hijriLabelEn: '12 Rabi\' al-Awwal 1448'),
      DiyanetDateRecord(kindId: 'uc_aylar', date: DateTime(2026, 12, 10), hijriLabelTr: '1 Recep 1448', hijriLabelEn: '1 Rajab 1448'),
      DiyanetDateRecord(kindId: 'regaip', date: DateTime(2026, 12, 10), hijriLabelTr: '1 Recep 1448', hijriLabelEn: '1 Rajab 1448'),
    ],
    2027: [
      DiyanetDateRecord(kindId: 'mirac', date: DateTime(2027, 1, 4), hijriLabelTr: '26 Recep 1448', hijriLabelEn: '26 Rajab 1448'),
      DiyanetDateRecord(kindId: 'berat', date: DateTime(2027, 1, 22), hijriLabelTr: '14 Şaban 1448', hijriLabelEn: '14 Sha\'ban 1448'),
      DiyanetDateRecord(kindId: 'ramazan_start', date: DateTime(2027, 2, 8), hijriLabelTr: '1 Ramazan 1448', hijriLabelEn: '1 Ramadan 1448'),
      DiyanetDateRecord(kindId: 'kadir', date: DateTime(2027, 3, 5), hijriLabelTr: '26 Ramazan 1448', hijriLabelEn: '26 Ramadan 1448'),
      DiyanetDateRecord(kindId: 'ramazan_arefe', date: DateTime(2027, 3, 8), hijriLabelTr: '29 Ramazan 1448', hijriLabelEn: '29 Ramadan 1448'),
      DiyanetDateRecord(kindId: 'ramazan_bayrami', date: DateTime(2027, 3, 9), hijriLabelTr: '1 Şevval 1448', hijriLabelEn: '1 Shawwal 1448'),
      DiyanetDateRecord(kindId: 'kurban_arefe', date: DateTime(2027, 5, 15), hijriLabelTr: '9 Zilhicce 1448', hijriLabelEn: '9 Dhu al-Hijjah 1448'),
      DiyanetDateRecord(kindId: 'kurban_bayrami', date: DateTime(2027, 5, 16), hijriLabelTr: '10 Zilhicce 1448', hijriLabelEn: '10 Dhu al-Hijjah 1448'),
      DiyanetDateRecord(kindId: 'hicri_yilbasi', date: DateTime(2027, 6, 6), hijriLabelTr: '1 Muharrem 1449', hijriLabelEn: '1 Muharram 1449'),
      DiyanetDateRecord(kindId: 'asure', date: DateTime(2027, 6, 15), hijriLabelTr: '10 Muharrem 1449', hijriLabelEn: '10 Muharram 1449'),
      DiyanetDateRecord(kindId: 'mevlid', date: DateTime(2027, 8, 14), hijriLabelTr: '12 Rebiülevvel 1449', hijriLabelEn: '12 Rabi\' al-Awwal 1449'),
      DiyanetDateRecord(kindId: 'uc_aylar', date: DateTime(2027, 11, 29), hijriLabelTr: '1 Recep 1449', hijriLabelEn: '1 Rajab 1449'),
      DiyanetDateRecord(kindId: 'regaip', date: DateTime(2027, 12, 2), hijriLabelTr: '4 Recep 1449', hijriLabelEn: '4 Rajab 1449'),
      DiyanetDateRecord(kindId: 'mirac', date: DateTime(2027, 12, 24), hijriLabelTr: '26 Recep 1449', hijriLabelEn: '26 Rajab 1449'),
    ],
    2028: [
      DiyanetDateRecord(kindId: 'berat', date: DateTime(2028, 1, 11), hijriLabelTr: '14 Şaban 1449', hijriLabelEn: '14 Sha\'ban 1449'),
      DiyanetDateRecord(kindId: 'ramazan_start', date: DateTime(2028, 1, 28), hijriLabelTr: '1 Ramazan 1449', hijriLabelEn: '1 Ramadan 1449'),
      DiyanetDateRecord(kindId: 'kadir', date: DateTime(2028, 2, 23), hijriLabelTr: '27 Ramazan 1449', hijriLabelEn: '27 Ramadan 1449'),
      DiyanetDateRecord(kindId: 'ramazan_arefe', date: DateTime(2028, 2, 25), hijriLabelTr: '29 Ramazan 1449', hijriLabelEn: '29 Ramadan 1449'),
      DiyanetDateRecord(kindId: 'ramazan_bayrami', date: DateTime(2028, 2, 26), hijriLabelTr: '1 Şevval 1449', hijriLabelEn: '1 Shawwal 1449'),
      DiyanetDateRecord(kindId: 'kurban_arefe', date: DateTime(2028, 5, 4), hijriLabelTr: '9 Zilhicce 1449', hijriLabelEn: '9 Dhu al-Hijjah 1449'),
      DiyanetDateRecord(kindId: 'kurban_bayrami', date: DateTime(2028, 5, 5), hijriLabelTr: '10 Zilhicce 1449', hijriLabelEn: '10 Dhu al-Hijjah 1449'),
      DiyanetDateRecord(kindId: 'hicri_yilbasi', date: DateTime(2028, 5, 25), hijriLabelTr: '1 Muharrem 1450', hijriLabelEn: '1 Muharram 1450'),
      DiyanetDateRecord(kindId: 'asure', date: DateTime(2028, 6, 3), hijriLabelTr: '10 Muharrem 1450', hijriLabelEn: '10 Muharram 1450'),
      DiyanetDateRecord(kindId: 'mevlid', date: DateTime(2028, 8, 2), hijriLabelTr: '11 Rebiülevvel 1450', hijriLabelEn: '11 Rabi\' al-Awwal 1450'),
      DiyanetDateRecord(kindId: 'uc_aylar', date: DateTime(2028, 11, 18), hijriLabelTr: '1 Recep 1450', hijriLabelEn: '1 Rajab 1450'),
      DiyanetDateRecord(kindId: 'regaip', date: DateTime(2028, 11, 23), hijriLabelTr: '6 Recep 1450', hijriLabelEn: '6 Rajab 1450'),
      DiyanetDateRecord(kindId: 'mirac', date: DateTime(2028, 12, 13), hijriLabelTr: '26 Recep 1450', hijriLabelEn: '26 Rajab 1450'),
      DiyanetDateRecord(kindId: 'berat', date: DateTime(2028, 12, 31), hijriLabelTr: '14 Şaban 1450', hijriLabelEn: '14 Sha\'ban 1450'),
    ],
    2029: [
      DiyanetDateRecord(kindId: 'ramazan_start', date: DateTime(2029, 1, 16), hijriLabelTr: '1 Ramazan 1450', hijriLabelEn: '1 Ramadan 1450'),
      DiyanetDateRecord(kindId: 'kadir', date: DateTime(2029, 2, 11), hijriLabelTr: '27 Ramazan 1450', hijriLabelEn: '27 Ramadan 1450'),
      DiyanetDateRecord(kindId: 'ramazan_arefe', date: DateTime(2029, 2, 13), hijriLabelTr: '29 Ramazan 1450', hijriLabelEn: '29 Ramadan 1450'),
      DiyanetDateRecord(kindId: 'ramazan_bayrami', date: DateTime(2029, 2, 14), hijriLabelTr: '1 Şevval 1450', hijriLabelEn: '1 Shawwal 1450'),
      DiyanetDateRecord(kindId: 'kurban_arefe', date: DateTime(2029, 4, 23), hijriLabelTr: '9 Zilhicce 1450', hijriLabelEn: '9 Dhu al-Hijjah 1450'),
      DiyanetDateRecord(kindId: 'kurban_bayrami', date: DateTime(2029, 4, 24), hijriLabelTr: '10 Zilhicce 1450', hijriLabelEn: '10 Dhu al-Hijjah 1450'),
      DiyanetDateRecord(kindId: 'hicri_yilbasi', date: DateTime(2029, 5, 14), hijriLabelTr: '1 Muharrem 1451', hijriLabelEn: '1 Muharram 1451'),
      DiyanetDateRecord(kindId: 'asure', date: DateTime(2029, 5, 23), hijriLabelTr: '10 Muharrem 1451', hijriLabelEn: '10 Muharram 1451'),
      DiyanetDateRecord(kindId: 'mevlid', date: DateTime(2029, 7, 23), hijriLabelTr: '12 Rebiülevvel 1451', hijriLabelEn: '12 Rabi\' al-Awwal 1451'),
      DiyanetDateRecord(kindId: 'uc_aylar', date: DateTime(2029, 11, 7), hijriLabelTr: '1 Recep 1451', hijriLabelEn: '1 Rajab 1451'),
      DiyanetDateRecord(kindId: 'regaip', date: DateTime(2029, 11, 8), hijriLabelTr: '2 Recep 1451', hijriLabelEn: '2 Rajab 1451'),
      DiyanetDateRecord(kindId: 'mirac', date: DateTime(2029, 12, 2), hijriLabelTr: '26 Recep 1451', hijriLabelEn: '26 Rajab 1451'),
      DiyanetDateRecord(kindId: 'berat', date: DateTime(2029, 12, 20), hijriLabelTr: '14 Şaban 1451', hijriLabelEn: '14 Sha\'ban 1451'),
    ],
    2030: [
      DiyanetDateRecord(kindId: 'ramazan_start', date: DateTime(2030, 1, 5), hijriLabelTr: '1 Ramazan 1451', hijriLabelEn: '1 Ramadan 1451'),
      DiyanetDateRecord(kindId: 'kadir', date: DateTime(2030, 1, 31), hijriLabelTr: '27 Ramazan 1451', hijriLabelEn: '27 Ramadan 1451'),
      DiyanetDateRecord(kindId: 'ramazan_arefe', date: DateTime(2030, 2, 3), hijriLabelTr: '29 Ramazan 1451', hijriLabelEn: '29 Ramadan 1451'),
      DiyanetDateRecord(kindId: 'ramazan_bayrami', date: DateTime(2030, 2, 4), hijriLabelTr: '1 Şevval 1451', hijriLabelEn: '1 Shawwal 1451'),
      DiyanetDateRecord(kindId: 'kurban_arefe', date: DateTime(2030, 4, 12), hijriLabelTr: '9 Zilhicce 1451', hijriLabelEn: '9 Dhu al-Hijjah 1451'),
      DiyanetDateRecord(kindId: 'kurban_bayrami', date: DateTime(2030, 4, 13), hijriLabelTr: '10 Zilhicce 1451', hijriLabelEn: '10 Dhu al-Hijjah 1451'),
      DiyanetDateRecord(kindId: 'hicri_yilbasi', date: DateTime(2030, 5, 4), hijriLabelTr: '1 Muharrem 1452', hijriLabelEn: '1 Muharram 1452'),
      DiyanetDateRecord(kindId: 'asure', date: DateTime(2030, 5, 13), hijriLabelTr: '10 Muharrem 1452', hijriLabelEn: '10 Muharram 1452'),
      DiyanetDateRecord(kindId: 'mevlid', date: DateTime(2030, 7, 12), hijriLabelTr: '11 Rebiülevvel 1452', hijriLabelEn: '11 Rabi\' al-Awwal 1452'),
      DiyanetDateRecord(kindId: 'uc_aylar', date: DateTime(2030, 10, 28), hijriLabelTr: '1 Recep 1452', hijriLabelEn: '1 Rajab 1452'),
      DiyanetDateRecord(kindId: 'regaip', date: DateTime(2030, 10, 31), hijriLabelTr: '4 Recep 1452', hijriLabelEn: '4 Rajab 1452'),
      DiyanetDateRecord(kindId: 'mirac', date: DateTime(2030, 11, 22), hijriLabelTr: '26 Recep 1452', hijriLabelEn: '26 Rajab 1452'),
      DiyanetDateRecord(kindId: 'berat', date: DateTime(2030, 12, 10), hijriLabelTr: '14 Şaban 1452', hijriLabelEn: '14 Sha\'ban 1452'),
      DiyanetDateRecord(kindId: 'ramazan_start', date: DateTime(2030, 12, 26), hijriLabelTr: '1 Ramazan 1452', hijriLabelEn: '1 Ramadan 1452'),
    ],
  };
}
