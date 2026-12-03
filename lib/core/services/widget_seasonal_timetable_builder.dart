import '../../features/namaz_vakitleri/domain/models/religious_calendar_models.dart';
import '../../features/namaz_vakitleri/services/religious_calendar_service.dart';
import '../utils/hijri_calendar.dart';
import 'prayer_times_service.dart';

/// Ana ekran widgetları için 3 günlük Ramazan imsakiyesi, 1 aylık Hicri vakit
/// çizelgesi ve yaklaşan 3 Diyanet dini günü üreten saf yardımcı.
abstract final class WidgetSeasonalTimetableBuilder {
  static String shortDate(DateTime d, bool isTr) {
    const tr = [
      '', 'Oca', 'Şub', 'Mar', 'Nis', 'May', 'Haz',
      'Tem', 'Ağu', 'Eyl', 'Eki', 'Kas', 'Ara',
    ];
    const en = [
      '', 'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${d.day} ${isTr ? tr[d.month] : en[d.month]}';
  }

  static String fullGregorianDate(DateTime d, bool isTr) =>
      '${shortDate(d, isTr)} ${d.year}';

  static String _shortWeekday(DateTime d, bool isTr) {
    const tr = ['', 'Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz'];
    const en = ['', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return isTr ? tr[d.weekday] : en[d.weekday];
  }

  static PrayerTimings _timingsForDay(
    String city,
    DateTime day,
    DateTime today,
    PrayerTimings todayTimings,
  ) {
    if (day.year == today.year &&
        day.month == today.month &&
        day.day == today.day) {
      return todayTimings;
    }
    return PrayerTimesService.calculateCalibratedPrayerTimesForDate(
      city: city,
      targetDate: day,
      referenceTodayTimings: todayTimings,
      referenceDate: today,
    );
  }

  static List<Map<String, dynamic>> buildThreeDayRows({
    required String city,
    required DateTime now,
    required PrayerTimings todayTimings,
    required int hijriOffsetDays,
    required bool isRamadan,
    required int ramadanCurrentDay,
    DateTime? kadirDate,
    required bool isTurkish,
  }) {
    final today = DateTime(now.year, now.month, now.day);
    final kadirDay = kadirDate == null
        ? null
        : DateTime(kadirDate.year, kadirDate.month, kadirDate.day);

    return List.generate(3, (offset) {
      final d = today.add(Duration(days: offset));
      final pt = _timingsForDay(city, d, today, todayTimings);
      final h = HijriDate.fromGregorian(d, offsetDays: hijriOffsetDays);
      final ramDay = ramadanCurrentDay + offset;
      final label = isRamadan
          ? (isTurkish ? '$ramDay. Gün' : 'Day $ramDay')
          : '${h.day} ${h.localizedMonthName(isTurkish: isTurkish)}';
      final dayTag = offset == 0
          ? (isTurkish ? 'Bugün' : 'Today')
          : offset == 1
              ? (isTurkish ? 'Yarın' : 'Tomorrow')
              : _shortWeekday(d, isTurkish);

      final isKadir = isRamadan &&
          ((kadirDay != null && d == kadirDay) || ramDay == 27);

      return <String, dynamic>{
        'label': label,
        'shortDate': shortDate(d, isTurkish),
        'dayTag': dayTag,
        'imsak': pt.fajr,
        'gunes': pt.sunrise,
        'ogle': pt.dhuhr,
        'ikindi': pt.asr,
        'aksam': pt.maghrib,
        'yatsi': pt.isha,
        'isToday': offset == 0,
        'isKadir': isKadir,
      };
    });
  }

  static Map<String, dynamic> buildHijriMonthSchedule({
    required String city,
    required DateTime now,
    required int hijriOffsetDays,
    required PrayerTimings todayTimings,
    required bool isTurkish,
  }) {
    final today = DateTime(now.year, now.month, now.day);
    final currentHijri =
        HijriDate.fromGregorian(today, offsetDays: hijriOffsetDays);

    var cursor = today;
    for (int step = 0; step < 31; step++) {
      final prev = cursor.subtract(const Duration(days: 1));
      final prevH = HijriDate.fromGregorian(prev, offsetDays: hijriOffsetDays);
      if (prevH.month != currentHijri.month || prevH.year != currentHijri.year) {
        break;
      }
      cursor = prev;
    }

    final monthDays = <Map<String, dynamic>>[];
    final fullRows = <({int hd, DateTime date, PrayerTimings pt, bool isToday})>[];
    for (int i = 0; i < 31; i++) {
      final d = cursor.add(Duration(days: i));
      final h = HijriDate.fromGregorian(d, offsetDays: hijriOffsetDays);
      if (h.month != currentHijri.month || h.year != currentHijri.year) {
        break;
      }
      final pt = _timingsForDay(city, d, today, todayTimings);
      final isToday = d == today;
      fullRows.add((hd: h.day, date: d, pt: pt, isToday: isToday));
      monthDays.add({
        'hd': h.day,
        'gd': shortDate(d, isTurkish),
        'im': pt.fajr,
        'ak': pt.maghrib,
        'today': isToday,
      });
    }

    final totalDays = fullRows.length.clamp(29, 30);
    final midIdx = (totalDays ~/ 2).clamp(0, fullRows.length - 1);
    final anchorIndices = [0, midIdx, fullRows.length - 1];
    final anchorTags = isTurkish
        ? ['Ay Başı (1.)', 'Ortası (${fullRows[midIdx].hd}.)', 'Ay Sonu (${fullRows.last.hd}.)']
        : ['Start (1st)', 'Mid (${fullRows[midIdx].hd}th)', 'End (${fullRows.last.hd}th)'];

    final milestones = <Map<String, dynamic>>[];
    for (int i = 0; i < anchorIndices.length; i++) {
      final item = fullRows[anchorIndices[i]];
      milestones.add({
        'hd': item.hd,
        'tag': anchorTags[i],
        'gd': shortDate(item.date, isTurkish),
        'im': item.pt.fajr,
        'og': item.pt.dhuhr,
        'ik': item.pt.asr,
        'ak': item.pt.maghrib,
        'ya': item.pt.isha,
        'isToday': item.isToday,
      });
    }

    final rollingDays = List.generate(3, (offset) {
      final d = today.add(Duration(days: offset));
      final h = HijriDate.fromGregorian(d, offsetDays: hijriOffsetDays);
      final pt = _timingsForDay(city, d, today, todayTimings);
      final dayTag = offset == 0
          ? (isTurkish ? 'Bugün' : 'Today')
          : offset == 1
              ? (isTurkish ? 'Yarın' : 'Tomorrow')
              : _shortWeekday(d, isTurkish);
      return <String, dynamic>{
        'hd': h.day,
        'monthShort': h.localizedMonthName(isTurkish: isTurkish),
        'dayTag': dayTag,
        'gd': shortDate(d, isTurkish),
        'im': pt.fajr,
        'og': pt.dhuhr,
        'ik': pt.asr,
        'ak': pt.maghrib,
        'ya': pt.isha,
        'isToday': offset == 0,
      };
    });

    final progressPct =
        ((currentHijri.day / totalDays) * 100).round().clamp(0, 100);

    return <String, dynamic>{
      'monthName': currentHijri.localizedMonthName(isTurkish: isTurkish),
      'year': currentHijri.year,
      'currentDay': currentHijri.day,
      'totalDays': totalDays,
      'progressPct': progressPct,
      'startDate': shortDate(fullRows.first.date, isTurkish),
      'endDate': shortDate(fullRows.last.date, isTurkish),
      'milestones': milestones,
      'rollingDays': rollingDays,
      'days': monthDays,
    };
  }

  static List<Map<String, dynamic>> buildUpcomingReligiousDays({
    required DateTime now,
    required int hijriOffsetDays,
    required bool isTurkish,
    int count = 3,
  }) {
    final today = DateTime(now.year, now.month, now.day);
    final entries = <ReligiousDayEntry>[
      ...ReligiousCalendarService.getAnnualEntries(
        today.year,
        includeVoluntaryFasts: false,
        hijriOffsetDays: hijriOffsetDays,
      ),
      ...ReligiousCalendarService.getAnnualEntries(
        today.year + 1,
        includeVoluntaryFasts: false,
        hijriOffsetDays: hijriOffsetDays,
      ),
    ]..sort((a, b) => a.date.compareTo(b.date));

    final upcoming = entries.where((e) => !e.date.isBefore(today)).take(count);
    return upcoming.map((e) {
      final daysLeft = e.date.difference(today).inDays;
      final isTonight = daysLeft == 0 ||
          (daysLeft == 1 && e.startsAtMaghrib && now.hour >= 18);
      return <String, dynamic>{
        'id': e.id,
        'emoji': e.emoji,
        'title': e.title(isTurkish),
        'shortDate': shortDate(e.date, isTurkish),
        'hijriLabel': e.hijriLabel(isTurkish),
        'daysLeft': daysLeft,
        'isTonight': isTonight,
      };
    }).toList();
  }

  static DateTime _resolveHijriMonthStart(
    DateTime today,
    HijriDate currentHijri,
    int hijriOffsetDays,
  ) {
    var cursor = today;
    for (int step = 0; step < 31; step++) {
      final prev = cursor.subtract(const Duration(days: 1));
      final prevH = HijriDate.fromGregorian(prev, offsetDays: hijriOffsetDays);
      if (prevH.month != currentHijri.month || prevH.year != currentHijri.year) {
        break;
      }
      cursor = prev;
    }
    return cursor;
  }

  static Map<String, dynamic> buildFullMonthImsakiye({
    required String city,
    required DateTime now,
    required PrayerTimings todayTimings,
    required int hijriOffsetDays,
    required bool isRamadan,
    required DateTime ramadanStart,
    required int ramadanTotalDays,
    required DateTime kadirDate,
    required bool isTurkish,
  }) {
    final today = DateTime(now.year, now.month, now.day);
    final currentHijri =
        HijriDate.fromGregorian(today, offsetDays: hijriOffsetDays);
    final kadirDay =
        DateTime(kadirDate.year, kadirDate.month, kadirDate.day);

    final days = <Map<String, dynamic>>[];
    int activeDayNumber = currentHijri.day;

    if (isRamadan) {
      final safeDays = ramadanTotalDays.clamp(29, 30);
      final start = DateTime(
        ramadanStart.year,
        ramadanStart.month,
        ramadanStart.day,
      );
      activeDayNumber = (today.difference(start).inDays + 1).clamp(1, safeDays);
      for (int i = 0; i < safeDays; i++) {
        final d = start.add(Duration(days: i));
        final pt = _timingsForDay(city, d, today, todayTimings);
        final isKadir = d == kadirDay || (i + 1) == 27;
        days.add(_formatFullImsakiyeRow(
          dayNum: i + 1,
          date: d,
          pt: pt,
          isToday: d == today,
          isKadir: isKadir,
          isEyyam: false,
          isTurkish: isTurkish,
        ));
      }
    } else {
      final start = _resolveHijriMonthStart(
        today,
        currentHijri,
        hijriOffsetDays,
      );
      for (int i = 0; i < 31; i++) {
        final d = start.add(Duration(days: i));
        final h = HijriDate.fromGregorian(d, offsetDays: hijriOffsetDays);
        if (h.month != currentHijri.month || h.year != currentHijri.year) {
          break;
        }
        final pt = _timingsForDay(city, d, today, todayTimings);
        days.add(_formatFullImsakiyeRow(
          dayNum: h.day,
          date: d,
          pt: pt,
          isToday: d == today,
          isKadir: false,
          isEyyam: h.day == 13 || h.day == 14 || h.day == 15,
          isTurkish: isTurkish,
        ));
      }
    }

    final monthName = currentHijri.localizedMonthName(isTurkish: isTurkish);
    final title = isRamadan
        ? (isTurkish ? 'Ramazan İmsakiyesi' : 'Ramadan Timetable')
        : (isTurkish
            ? '$monthName İmsakiyesi'
            : '$monthName Timetable');

    return <String, dynamic>{
      'isRamadan': isRamadan,
      'title': title,
      'hijriYear': currentHijri.year,
      'monthName': monthName,
      'currentDay': activeDayNumber,
      'totalDays': days.length,
      'kadirDateStr': isRamadan ? shortDate(kadirDay, isTurkish) : '',
      'startDate': days.isNotEmpty ? days.first['gd'] : '',
      'endDate': days.isNotEmpty ? days.last['gd'] : '',
      'days': days,
    };
  }

  static Map<String, dynamic> _formatFullImsakiyeRow({
    required int dayNum,
    required DateTime date,
    required PrayerTimings pt,
    required bool isToday,
    required bool isKadir,
    required bool isEyyam,
    required bool isTurkish,
  }) {
    return <String, dynamic>{
      'd': dayNum,
      'gd': shortDate(date, isTurkish),
      'wd': _shortWeekday(date, isTurkish),
      'im': pt.fajr,
      'gn': pt.sunrise,
      'og': pt.dhuhr,
      'ik': pt.asr,
      'ak': pt.maghrib,
      'ya': pt.isha,
      'today': isToday,
      'fri': date.weekday == DateTime.friday,
      'kadir': isKadir,
      'eyyam': isEyyam,
    };
  }
}
