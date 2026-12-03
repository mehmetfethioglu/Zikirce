import '../../../../core/utils/hijri_calendar.dart';
import '../data/diyanet_religious_days_catalog.dart';
import '../domain/models/religious_calendar_models.dart';

/// Diyanet 2025–2030 takvimi + Hicri ofset + Üç Aylar & Ramazan faz hesaplayıcı.
abstract final class ReligiousCalendarService {
  static DateTime _dayOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  static ReligiousDayEntry _buildEntry({
    required OccasionTemplate tpl,
    required DateTime date,
    required String hijriLabelTr,
    required String hijriLabelEn,
  }) {
    final dateTag =
        '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
    return ReligiousDayEntry(
      id: '${tpl.id}_$dateTag',
      titleTr: tpl.titleTr,
      titleEn: tpl.titleEn,
      date: date,
      hijriLabelTr: hijriLabelTr,
      hijriLabelEn: hijriLabelEn,
      category: tpl.category,
      emoji: tpl.emoji,
      summaryTr: tpl.summaryTr,
      summaryEn: tpl.summaryEn,
      virtueTr: tpl.virtueTr,
      virtueEn: tpl.virtueEn,
      recommendedActsTr: tpl.actsTr,
      recommendedActsEn: tpl.actsEn,
      recommendedZikirTr: tpl.zikirTr,
      recommendedZikirEn: tpl.zikirEn,
      arabicDua: tpl.arabicDua,
      duaTransliteration: tpl.duaTranslit,
      duaMeaningTr: tpl.duaMeaningTr,
      duaMeaningEn: tpl.duaMeaningEn,
      greetingTr: tpl.greetingTr,
      greetingEn: tpl.greetingEn,
      startsAtMaghrib: tpl.startsAtMaghrib,
    );
  }

  static List<ReligiousDayEntry> _buildAlgorithmicYearEntries(
    int year,
    int hijriOffsetDays,
  ) {
    final entries = <ReligiousDayEntry>[];
    final seenKinds = <String>{};
    final start = DateTime(year, 1, 1);
    final end = DateTime(year, 12, 31);
    for (var d = start; !d.isAfter(end); d = d.add(const Duration(days: 1))) {
      final h = HijriDate.fromGregorian(d, offsetDays: hijriOffsetDays);
      String? kindId;
      if (h.month == 1 && h.day == 1) kindId = 'hicri_yilbasi';
      if (h.month == 1 && h.day == 10) kindId = 'asure';
      if (h.month == 3 && h.day == 12) kindId = 'mevlid';
      if (h.month == 7 && h.day == 1) kindId = 'uc_aylar';
      if (h.month == 7 && h.day <= 7 && d.weekday == DateTime.thursday) {
        kindId = 'regaip';
      }
      if (h.month == 7 && h.day == 27) kindId = 'mirac';
      if (h.month == 8 && h.day == 15) kindId = 'berat';
      if (h.month == 9 && h.day == 1) kindId = 'ramazan_start';
      if (h.month == 9 && h.day == 27) kindId = 'kadir';
      if (h.month == 10 && h.day == 1) kindId = 'ramazan_bayrami';
      if (h.month == 12 && h.day == 9) kindId = 'kurban_arefe';
      if (h.month == 12 && h.day == 10) kindId = 'kurban_bayrami';
      if (kindId == null) continue;
      final dedupe = '${kindId}_${h.year}';
      if (!seenKinds.add(dedupe)) continue;
      final tpl = DiyanetReligiousDaysCatalog.templates[kindId];
      if (tpl == null) continue;
      entries.add(
        _buildEntry(
          tpl: tpl,
          date: d,
          hijriLabelTr: h.format(isTurkish: true),
          hijriLabelEn: h.format(isTurkish: false),
        ),
      );
    }
    return entries;
  }

  static List<ReligiousDayEntry> _officialEntriesForYear(
    int year,
    int hijriOffsetDays,
  ) {
    final records = DiyanetReligiousDaysCatalog.officialYearRecords[year];
    if (records == null) {
      return _buildAlgorithmicYearEntries(year, hijriOffsetDays);
    }
    return records.map((rec) {
      final tpl = DiyanetReligiousDaysCatalog.templates[rec.kindId]!;
      final shifted = hijriOffsetDays == 0
          ? rec.date
          : rec.date.add(Duration(days: hijriOffsetDays));
      return _buildEntry(
        tpl: tpl,
        date: shifted,
        hijriLabelTr: rec.hijriLabelTr,
        hijriLabelEn: rec.hijriLabelEn,
      );
    }).toList();
  }

  static List<ReligiousDayEntry> _buildEyyamiBiydForYear(
    int year,
    int hijriOffsetDays,
  ) {
    final result = <ReligiousDayEntry>[];
    final start = DateTime(year, 1, 1);
    final end = DateTime(year, 12, 31);
    for (var d = start; !d.isAfter(end); d = d.add(const Duration(days: 1))) {
      final h = HijriDate.fromGregorian(d, offsetDays: hijriOffsetDays);
      if (h.day == 13 || h.day == 14 || h.day == 15) {
        if (h.month == 9) continue; // Ramazan zaten oruç ayı
        final mTr = h.localizedMonthName(isTurkish: true);
        final mEn = h.localizedMonthName(isTurkish: false);
        result.add(
          ReligiousDayEntry(
            id: 'eyyam_${d.year}-${d.month}-${d.day}',
            titleTr: 'Eyyam-ı Biyd Orucu (${h.day} $mTr)',
            titleEn: 'Ayyam al-Bid Fast (${h.day} $mEn)',
            date: d,
            hijriLabelTr: h.format(isTurkish: true),
            hijriLabelEn: h.format(isTurkish: false),
            category: ReligiousDayCategory.voluntaryFast,
            emoji: '🌕',
            summaryTr: 'Her Hicri ayın 13, 14 ve 15. günlerinde tutulan sünnet nafile oruç.',
            summaryEn: 'Sunnah voluntary fast on the 13th, 14th, and 15th of each Hijri month.',
            virtueTr: 'Hz. Peygamber (s.a.v.) her ayın aydınlık (dolunay) günlerinde üç gün oruç tutmayı tavsiye etmiştir.',
            virtueEn: 'The Prophet (pbuh) recommended fasting the three bright white-moon days each month.',
            recommendedActsTr: const ['Nafile oruç tutmak', 'İftar vaktinde dua etmek'],
            recommendedActsEn: const ['Observe voluntary fasting', 'Make du\'a at Iftar'],
            recommendedZikirTr: 'Elhamdülillah (33x)',
            recommendedZikirEn: 'Alhamdulillah (33x)',
            arabicDua: 'اللَّهُمَّ لَكَ صُمْتُ وَعَلَى رِزْقِكَ أَفْطَرْتُ',
            duaTransliteration: 'Allahümme leke sumtü ve alâ rızkıke eftartü',
            duaMeaningTr: 'Allah\'ım! Senin rızan için oruç tuttum ve Senin rızkınla orucumu açtım.',
            duaMeaningEn: 'O Allah, for You I fasted and with Your provision I break my fast.',
            greetingTr: 'Hayırlı Oruçlar',
            greetingEn: 'Blessed Fast',
          ),
        );
      }
    }
    return result;
  }

  /// Returns entries for [year], optionally including Eyyam-ı Biyd voluntary fasts.
  static List<ReligiousDayEntry> getAnnualEntries(
    int year, {
    bool includeVoluntaryFasts = false,
    int hijriOffsetDays = 0,
  }) {
    final base = _officialEntriesForYear(year, hijriOffsetDays);
    if (!includeVoluntaryFasts) {
      base.sort((a, b) => a.date.compareTo(b.date));
      return base;
    }
    final combined = [
      ...base,
      ..._buildEyyamiBiydForYear(year, hijriOffsetDays),
    ]..sort((a, b) => a.date.compareTo(b.date));
    return combined;
  }

  static ({DateTime start, DateTime end, List<ReligiousDayEntry> milestones})
      _resolveThreeMonthsWindow(
    DateTime today,
    List<ReligiousDayEntry> allNear,
  ) {
    final ucAylarStarts = allNear
        .where((e) => e.id.startsWith('uc_aylar_'))
        .toList()
      ..sort((a, b) => a.date.compareTo(b.date));
    final bayrams = allNear
        .where((e) => e.id.startsWith('ramazan_bayrami_'))
        .toList()
      ..sort((a, b) => a.date.compareTo(b.date));

    for (final startEntry in ucAylarStarts) {
      final matchingBayram = bayrams.firstWhere(
        (b) => b.date.isAfter(startEntry.date) &&
            b.date.difference(startEntry.date).inDays <= 100,
        orElse: () => startEntry,
      );
      final endDate = matchingBayram == startEntry
          ? startEntry.date.add(const Duration(days: 89))
          : matchingBayram.date.subtract(const Duration(days: 1));
      if (!today.isBefore(startEntry.date) && !today.isAfter(endDate)) {
        final milestones = allNear
            .where((e) =>
                !e.date.isBefore(startEntry.date) &&
                !e.date.isAfter(endDate) &&
                (e.category == ReligiousDayCategory.kandil ||
                    e.id.startsWith('ramazan_start')))
            .toList()
          ..sort((a, b) => a.date.compareTo(b.date));
        return (start: startEntry.date, end: endDate, milestones: milestones);
      }
    }

    final nextStart = ucAylarStarts.firstWhere(
      (e) => !e.date.isBefore(today),
      orElse: () => ucAylarStarts.last,
    );
    final nextBayram = bayrams.firstWhere(
      (b) => b.date.isAfter(nextStart.date) &&
          b.date.difference(nextStart.date).inDays <= 100,
      orElse: () => nextStart,
    );
    final nextEnd = nextBayram == nextStart
        ? nextStart.date.add(const Duration(days: 89))
        : nextBayram.date.subtract(const Duration(days: 1));
    final milestones = allNear
        .where((e) =>
            !e.date.isBefore(nextStart.date) &&
            !e.date.isAfter(nextEnd) &&
            (e.category == ReligiousDayCategory.kandil ||
                e.id.startsWith('ramazan_start')))
        .toList()
      ..sort((a, b) => a.date.compareTo(b.date));
    return (start: nextStart.date, end: nextEnd, milestones: milestones);
  }

  static RamadanStatus _resolveRamadanStatus(
    DateTime today,
    List<ReligiousDayEntry> allNear,
  ) {
    final starts = allNear
        .where((e) => e.id.startsWith('ramazan_start_'))
        .toList()
      ..sort((a, b) => a.date.compareTo(b.date));
    final bayrams = allNear
        .where((e) => e.id.startsWith('ramazan_bayrami_'))
        .toList()
      ..sort((a, b) => a.date.compareTo(b.date));
    final kadirs = allNear
        .where((e) => e.id.startsWith('kadir_'))
        .toList()
      ..sort((a, b) => a.date.compareTo(b.date));

    DateTime chosenStart = starts.last.date;
    DateTime chosenEnd = chosenStart.add(const Duration(days: 29));
    for (final s in starts) {
      final matchingB = bayrams.firstWhere(
        (b) => b.date.isAfter(s.date) && b.date.difference(s.date).inDays <= 35,
        orElse: () => s,
      );
      final eDate = matchingB == s
          ? s.date.add(const Duration(days: 29))
          : matchingB.date.subtract(const Duration(days: 1));
      if (!today.isBefore(s.date) && !today.isAfter(eDate)) {
        chosenStart = s.date;
        chosenEnd = eDate;
        break;
      }
      if (!s.date.isBefore(today)) {
        chosenStart = s.date;
        chosenEnd = eDate;
        break;
      }
    }

    final totalDays = chosenEnd.difference(chosenStart).inDays + 1;
    final kadir = kadirs.firstWhere(
      (k) => !k.date.isBefore(chosenStart) && !k.date.isAfter(chosenEnd),
      orElse: () => ReligiousDayEntry(
        id: 'kadir_fallback',
        titleTr: 'Kadir Gecesi',
        titleEn: 'Laylat al-Qadr',
        date: chosenStart.add(const Duration(days: 26)),
        hijriLabelTr: '27 Ramazan',
        hijriLabelEn: '27 Ramadan',
        category: ReligiousDayCategory.kandil,
        emoji: '🌟',
        summaryTr: '',
        summaryEn: '',
        virtueTr: '',
        virtueEn: '',
        recommendedActsTr: const [],
        recommendedActsEn: const [],
        recommendedZikirTr: '',
        recommendedZikirEn: '',
        arabicDua: '',
        duaTransliteration: '',
        duaMeaningTr: '',
        duaMeaningEn: '',
        greetingTr: '',
        greetingEn: '',
      ),
    );

    final isActive = !today.isBefore(chosenStart) && !today.isAfter(chosenEnd);
    final currentDay =
        isActive ? today.difference(chosenStart).inDays + 1 : 0;
    final daysUntil = isActive ? 0 : chosenStart.difference(today).inDays;
    final isLastTen = isActive && currentDay >= 21;
    final isOdd = isLastTen && currentDay.isOdd;

    return RamadanStatus(
      isActive: isActive,
      currentDay: currentDay,
      totalDays: totalDays.clamp(29, 30),
      daysUntilStart: daysUntil < 0 ? 0 : daysUntil,
      startDate: chosenStart,
      endDate: chosenEnd,
      kadirDate: kadir.date,
      isLastTenNights: isLastTen,
      isOddNight: isOdd,
    );
  }

  /// Computes full seasonal overview for [now] with optional [hijriOffsetDays] (-1..1).
  static SpiritualCalendarOverview getOverview(
    DateTime now, {
    int hijriOffsetDays = 0,
  }) {
    final today = _dayOnly(now);
    final hijri = HijriDate.fromGregorian(today, offsetDays: hijriOffsetDays);
    final allNear = <ReligiousDayEntry>[
      ..._officialEntriesForYear(today.year - 1, hijriOffsetDays),
      ..._officialEntriesForYear(today.year, hijriOffsetDays),
      ..._officialEntriesForYear(today.year + 1, hijriOffsetDays),
    ]..sort((a, b) => a.date.compareTo(b.date));

    final annualEntries = getAnnualEntries(
      today.year,
      includeVoluntaryFasts: false,
      hijriOffsetDays: hijriOffsetDays,
    );

    final upcoming = allNear
        .where((e) => !e.date.isBefore(today))
        .toList()
      ..sort((a, b) => a.date.compareTo(b.date));
    final nextDay = upcoming.isNotEmpty ? upcoming.first : allNear.last;
    final coinciding = upcoming.where((e) => e.date == nextDay.date).toList();
    final daysUntilNext = nextDay.date.difference(today).inDays;
    final isTonight = daysUntilNext == 0 ||
        (daysUntilNext == 1 &&
            coinciding.any((e) => e.startsAtMaghrib) &&
            now.hour >= 18);

    final ramadanStatus = _resolveRamadanStatus(today, allNear);
    final window = _resolveThreeMonthsWindow(today, allNear);
    final isThreeMonths =
        !today.isBefore(window.start) && !today.isAfter(window.end);

    int monthIdx = 0;
    if (isThreeMonths) {
      if (ramadanStatus.isActive) {
        monthIdx = 3;
      } else {
        final elapsed = today.difference(window.start).inDays;
        monthIdx = elapsed < 30 ? 1 : 2;
      }
    }

    final totalThreeMonthsDays =
        (window.end.difference(window.start).inDays + 1).clamp(88, 92);
    final dayInSeason =
        isThreeMonths ? today.difference(window.start).inDays + 1 : 0;
    final threeMonthsProgress = isThreeMonths
        ? (dayInSeason / totalThreeMonthsDays).clamp(0.0, 1.0)
        : 0.0;
    final daysUntilThreeMonths =
        isThreeMonths ? 0 : window.start.difference(today).inDays.clamp(0, 365);

    final seasonKind = ramadanStatus.isActive
        ? SpiritualSeasonKind.ramadan
        : (isThreeMonths
            ? SpiritualSeasonKind.threeMonths
            : SpiritualSeasonKind.regular);

    return SpiritualCalendarOverview(
      hijriDate: hijri,
      seasonKind: seasonKind,
      nextReligiousDay: nextDay,
      coincidingNextDays: coinciding.isEmpty ? [nextDay] : coinciding,
      daysUntilNextReligiousDay: daysUntilNext < 0 ? 0 : daysUntilNext,
      isSpecialDayTonight: isTonight,
      threeMonthsStatus: ThreeMonthsStatus(
        isActive: isThreeMonths,
        currentMonthIndex: monthIdx,
        dayInSeason: dayInSeason,
        totalSeasonDays: totalThreeMonthsDays,
        progress: threeMonthsProgress,
        daysUntilStart: daysUntilThreeMonths,
        startDate: window.start,
        endDate: window.end,
        milestones: window.milestones,
      ),
      ramadanStatus: ramadanStatus,
      annualEntries: annualEntries,
    );
  }
}
