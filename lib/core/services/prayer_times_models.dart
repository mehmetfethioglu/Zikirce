import '../utils/hijri_calendar.dart';

class PrayerTimings {
  final String fajr; // İmsak
  final String sunrise; // Güneş
  final String dhuhr; // Öğle
  final String asr; // İkindi
  final String maghrib; // Akşam
  final String isha; // Yatsı
  final String date;
  final String? hijriDay;
  final String? hijriMonth;
  final String? hijriYear;

  PrayerTimings({
    required this.fajr,
    required this.sunrise,
    required this.dhuhr,
    required this.asr,
    required this.maghrib,
    required this.isha,
    required this.date,
    this.hijriDay,
    this.hijriMonth,
    this.hijriYear,
  });

  factory PrayerTimings.fromJson(
    Map<String, dynamic> json,
    String dateStr, [
    Map<String, dynamic>? hijriJson,
  ]) {
    final parsedDate = DateTime.tryParse(dateStr) ?? DateTime.now();
    final calcHijri = HijriDate.fromGregorian(parsedDate);

    String? hDay = json['hijriDay']?.toString() ??
        json['HijriDay']?.toString() ??
        hijriJson?['day']?.toString();
    String? hMonth =
        json['hijriMonth']?.toString() ?? json['HijriMonth']?.toString();
    String? hYear = json['hijriYear']?.toString() ??
        json['HijriYear']?.toString() ??
        hijriJson?['year']?.toString();

    if (hMonth == null && hijriJson != null) {
      final monthNum =
          int.tryParse(hijriJson['month']?['number']?.toString() ?? '');
      if (monthNum != null && monthNum >= 1 && monthNum <= 12) {
        hMonth = HijriDate.monthNamesTr[monthNum - 1];
      } else {
        final enName = hijriJson['month']?['en']?.toString();
        if (enName != null && enName.isNotEmpty) {
          hMonth = HijriDate.translateMonth(enName);
        }
      }
    } else if (hMonth != null) {
      hMonth = HijriDate.translateMonth(hMonth);
    }

    hDay ??= calcHijri.day.toString();
    hMonth ??= calcHijri.monthName;
    hYear ??= calcHijri.year.toString();

    return PrayerTimings(
      fajr: _cleanTime(
        json['Fajr']?.toString() ??
            json['Imsak']?.toString() ??
            json['fajr']?.toString() ??
            '04:04',
      ),
      sunrise: _cleanTime(
        json['Sunrise']?.toString() ??
            json['Gunes']?.toString() ??
            json['sunrise']?.toString() ??
            '05:41',
      ),
      dhuhr: _cleanTime(
        json['Dhuhr']?.toString() ??
            json['Ogle']?.toString() ??
            json['dhuhr']?.toString() ??
            '12:33',
      ),
      asr: _cleanTime(
        json['Asr']?.toString() ??
            json['Ikindi']?.toString() ??
            json['asr']?.toString() ??
            '16:15',
      ),
      maghrib: _cleanTime(
        json['Maghrib']?.toString() ??
            json['Aksam']?.toString() ??
            json['maghrib']?.toString() ??
            '19:14',
      ),
      isha: _cleanTime(
        json['Isha']?.toString() ??
            json['Yatsi']?.toString() ??
            json['isha']?.toString() ??
            '20:34',
      ),
      date: dateStr,
      hijriDay: hDay,
      hijriMonth: hMonth,
      hijriYear: hYear,
    );
  }

  Map<String, dynamic> toJson() => {
        'fajr': fajr,
        'sunrise': sunrise,
        'dhuhr': dhuhr,
        'asr': asr,
        'maghrib': maghrib,
        'isha': isha,
        'date': date,
        'hijriDay': hijriDay,
        'hijriMonth': hijriMonth,
        'hijriYear': hijriYear,
      };

  static String _cleanTime(String raw) {
    final match = RegExp(r'\d{2}:\d{2}').firstMatch(raw);
    return match?.group(0) ?? raw;
  }
}

class NextPrayerInfo {
  final String name; // e.g. "İkindi"
  final String nextPrayerNameWithSuffix; // e.g. "İkindi vaktine kalan süre"
  final String time; // e.g. "16:15"
  final Duration remaining;
  final String formattedRemaining; // "00:26:47"
  final double progress; // 0.0 to 1.0 between current and next prayer
  final int activePrayerIndex; // 0: İmsak, 1: Güneş, 2: Öğle, 3: İkindi, 4: Akşam, 5: Yatsı

  NextPrayerInfo({
    required this.name,
    required this.nextPrayerNameWithSuffix,
    required this.time,
    required this.remaining,
    required this.formattedRemaining,
    required this.progress,
    required this.activePrayerIndex,
  });
}
