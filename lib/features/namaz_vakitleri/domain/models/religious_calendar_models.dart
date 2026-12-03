import 'package:flutter/foundation.dart';
import '../../../../core/utils/hijri_calendar.dart';

enum ReligiousDayCategory {
  kandil,
  bayram,
  threeMonths,
  ramadan,
  sacredDay,
  voluntaryFast,
}

enum SpiritualSeasonKind {
  regular,
  threeMonths,
  ramadan,
}

enum RamadanFastStatus {
  none,
  fasted,
  excused,
}

@immutable
class ReligiousDayEntry {
  final String id;
  final String titleTr;
  final String titleEn;
  final DateTime date;
  final String hijriLabelTr;
  final String hijriLabelEn;
  final ReligiousDayCategory category;
  final String emoji;
  final String summaryTr;
  final String summaryEn;
  final String virtueTr;
  final String virtueEn;
  final List<String> recommendedActsTr;
  final List<String> recommendedActsEn;
  final String recommendedZikirTr;
  final String recommendedZikirEn;
  final String arabicDua;
  final String duaTransliteration;
  final String duaMeaningTr;
  final String duaMeaningEn;
  final String greetingTr;
  final String greetingEn;
  final bool startsAtMaghrib;

  const ReligiousDayEntry({
    required this.id,
    required this.titleTr,
    required this.titleEn,
    required this.date,
    required this.hijriLabelTr,
    required this.hijriLabelEn,
    required this.category,
    required this.emoji,
    required this.summaryTr,
    required this.summaryEn,
    required this.virtueTr,
    required this.virtueEn,
    required this.recommendedActsTr,
    required this.recommendedActsEn,
    required this.recommendedZikirTr,
    required this.recommendedZikirEn,
    required this.arabicDua,
    required this.duaTransliteration,
    required this.duaMeaningTr,
    required this.duaMeaningEn,
    required this.greetingTr,
    required this.greetingEn,
    this.startsAtMaghrib = false,
  });

  String title(bool isTr) => isTr ? titleTr : titleEn;
  String hijriLabel(bool isTr) => isTr ? hijriLabelTr : hijriLabelEn;
  String summary(bool isTr) => isTr ? summaryTr : summaryEn;
  String virtue(bool isTr) => isTr ? virtueTr : virtueEn;
  List<String> recommendedActs(bool isTr) =>
      isTr ? recommendedActsTr : recommendedActsEn;
  String recommendedZikir(bool isTr) =>
      isTr ? recommendedZikirTr : recommendedZikirEn;
  String duaMeaning(bool isTr) => isTr ? duaMeaningTr : duaMeaningEn;
  String greeting(bool isTr) => isTr ? greetingTr : greetingEn;
}

@immutable
class ThreeMonthsStatus {
  final bool isActive;
  final int currentMonthIndex; // 0: inactive, 1: Recep, 2: Şaban, 3: Ramazan
  final int dayInSeason;
  final int totalSeasonDays;
  final double progress;
  final int daysUntilStart;
  final DateTime startDate;
  final DateTime endDate;
  final List<ReligiousDayEntry> milestones;

  const ThreeMonthsStatus({
    required this.isActive,
    required this.currentMonthIndex,
    required this.dayInSeason,
    required this.totalSeasonDays,
    required this.progress,
    required this.daysUntilStart,
    required this.startDate,
    required this.endDate,
    required this.milestones,
  });
}

@immutable
class RamadanStatus {
  final bool isActive;
  final int currentDay;
  final int totalDays;
  final int daysUntilStart;
  final DateTime startDate;
  final DateTime endDate;
  final DateTime kadirDate;
  final bool isLastTenNights;
  final bool isOddNight;

  const RamadanStatus({
    required this.isActive,
    required this.currentDay,
    required this.totalDays,
    required this.daysUntilStart,
    required this.startDate,
    required this.endDate,
    required this.kadirDate,
    required this.isLastTenNights,
    required this.isOddNight,
  });
}

@immutable
class RamadanDayLog {
  final String dateStr;
  final RamadanFastStatus fastStatus;
  final bool teravihDone;
  final bool mukabeleDone;
  final bool sadaqaDone;

  const RamadanDayLog({
    required this.dateStr,
    this.fastStatus = RamadanFastStatus.none,
    this.teravihDone = false,
    this.mukabeleDone = false,
    this.sadaqaDone = false,
  });

  RamadanDayLog copyWith({
    RamadanFastStatus? fastStatus,
    bool? teravihDone,
    bool? mukabeleDone,
    bool? sadaqaDone,
  }) {
    return RamadanDayLog(
      dateStr: dateStr,
      fastStatus: fastStatus ?? this.fastStatus,
      teravihDone: teravihDone ?? this.teravihDone,
      mukabeleDone: mukabeleDone ?? this.mukabeleDone,
      sadaqaDone: sadaqaDone ?? this.sadaqaDone,
    );
  }

  Map<String, dynamic> toJson() => {
        'dateStr': dateStr,
        'fastStatus': fastStatus.name,
        'teravihDone': teravihDone,
        'mukabeleDone': mukabeleDone,
        'sadaqaDone': sadaqaDone,
      };

  factory RamadanDayLog.fromJson(Map<String, dynamic> json) {
    final rawStatus = json['fastStatus']?.toString() ?? 'none';
    final status = RamadanFastStatus.values.firstWhere(
      (v) => v.name == rawStatus,
      orElse: () => RamadanFastStatus.none,
    );
    return RamadanDayLog(
      dateStr: json['dateStr']?.toString() ?? '',
      fastStatus: status,
      teravihDone: json['teravihDone'] == true,
      mukabeleDone: json['mukabeleDone'] == true,
      sadaqaDone: json['sadaqaDone'] == true,
    );
  }
}

@immutable
class ImsakiyeDayRow {
  final int ramadanDay;
  final DateTime date;
  final String dateStr;
  final String imsak;
  final String gunes;
  final String ogle;
  final String ikindi;
  final String aksam;
  final String yatsi;
  final bool isKadirNight;
  final bool isToday;

  const ImsakiyeDayRow({
    required this.ramadanDay,
    required this.date,
    required this.dateStr,
    required this.imsak,
    required this.gunes,
    required this.ogle,
    required this.ikindi,
    required this.aksam,
    required this.yatsi,
    required this.isKadirNight,
    required this.isToday,
  });
}

@immutable
class SpiritualCalendarOverview {
  final HijriDate hijriDate;
  final SpiritualSeasonKind seasonKind;
  final ReligiousDayEntry nextReligiousDay;
  final List<ReligiousDayEntry> coincidingNextDays;
  final int daysUntilNextReligiousDay;
  final bool isSpecialDayTonight;
  final ThreeMonthsStatus threeMonthsStatus;
  final RamadanStatus ramadanStatus;
  final List<ReligiousDayEntry> annualEntries;

  const SpiritualCalendarOverview({
    required this.hijriDate,
    required this.seasonKind,
    required this.nextReligiousDay,
    this.coincidingNextDays = const [],
    required this.daysUntilNextReligiousDay,
    required this.isSpecialDayTonight,
    required this.threeMonthsStatus,
    required this.ramadanStatus,
    required this.annualEntries,
  });

  String combinedNextTitle(bool isTr) {
    if (coincidingNextDays.length <= 1) return nextReligiousDay.title(isTr);
    return coincidingNextDays.map((e) => e.title(isTr)).join(' & ');
  }
}
