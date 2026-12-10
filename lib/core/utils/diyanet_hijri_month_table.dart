/// 2025–2030 Diyanet İşleri Başkanlığı resmi Hicri ay başlangıç tablosu (SSOT).
class DiyanetHijriMonthStart {
  final int gregYear;
  final int gregMonth;
  final int gregDay;
  final int hijriYear;
  final int hijriMonth;

  const DiyanetHijriMonthStart(
    this.gregYear,
    this.gregMonth,
    this.gregDay,
    this.hijriYear,
    this.hijriMonth,
  );

  DateTime get utcDate => DateTime.utc(gregYear, gregMonth, gregDay);
}

abstract final class DiyanetHijriMonthTable {
  static final DateTime _minStart = DateTime.utc(2025, 1, 1);
  static final DateTime _exclusiveEnd = DateTime.utc(2031, 1, 25);

  static const List<DiyanetHijriMonthStart> _monthStarts = [
    // Hicri 1446 (2025 H1)
    DiyanetHijriMonthStart(2025, 1, 1, 1446, 7),
    DiyanetHijriMonthStart(2025, 1, 31, 1446, 8),
    DiyanetHijriMonthStart(2025, 3, 1, 1446, 9),
    DiyanetHijriMonthStart(2025, 3, 30, 1446, 10),
    DiyanetHijriMonthStart(2025, 4, 29, 1446, 11),
    DiyanetHijriMonthStart(2025, 5, 28, 1446, 12),
    // Hicri 1447 (2025 H2 – 2026 H1)
    DiyanetHijriMonthStart(2025, 6, 26, 1447, 1),
    DiyanetHijriMonthStart(2025, 7, 26, 1447, 2),
    DiyanetHijriMonthStart(2025, 8, 24, 1447, 3),
    DiyanetHijriMonthStart(2025, 9, 23, 1447, 4),
    DiyanetHijriMonthStart(2025, 10, 23, 1447, 5),
    DiyanetHijriMonthStart(2025, 11, 21, 1447, 6),
    DiyanetHijriMonthStart(2025, 12, 21, 1447, 7),
    DiyanetHijriMonthStart(2026, 1, 20, 1447, 8),
    DiyanetHijriMonthStart(2026, 2, 19, 1447, 9),
    DiyanetHijriMonthStart(2026, 3, 20, 1447, 10),
    DiyanetHijriMonthStart(2026, 4, 18, 1447, 11),
    DiyanetHijriMonthStart(2026, 5, 18, 1447, 12),
    // Hicri 1448 (2026 H2 – 2027 H1)
    DiyanetHijriMonthStart(2026, 6, 16, 1448, 1),
    DiyanetHijriMonthStart(2026, 7, 15, 1448, 2),
    DiyanetHijriMonthStart(2026, 8, 14, 1448, 3),
    DiyanetHijriMonthStart(2026, 9, 12, 1448, 4),
    DiyanetHijriMonthStart(2026, 10, 12, 1448, 5),
    DiyanetHijriMonthStart(2026, 11, 10, 1448, 6),
    DiyanetHijriMonthStart(2026, 12, 10, 1448, 7),
    DiyanetHijriMonthStart(2027, 1, 9, 1448, 8),
    DiyanetHijriMonthStart(2027, 2, 8, 1448, 9),
    DiyanetHijriMonthStart(2027, 3, 9, 1448, 10),
    DiyanetHijriMonthStart(2027, 4, 8, 1448, 11),
    DiyanetHijriMonthStart(2027, 5, 7, 1448, 12),
    // Hicri 1449 (2027 H2 – 2028 H1)
    DiyanetHijriMonthStart(2027, 6, 6, 1449, 1),
    DiyanetHijriMonthStart(2027, 7, 5, 1449, 2),
    DiyanetHijriMonthStart(2027, 8, 3, 1449, 3),
    DiyanetHijriMonthStart(2027, 9, 2, 1449, 4),
    DiyanetHijriMonthStart(2027, 10, 1, 1449, 5),
    DiyanetHijriMonthStart(2027, 10, 31, 1449, 6),
    DiyanetHijriMonthStart(2027, 11, 29, 1449, 7),
    DiyanetHijriMonthStart(2027, 12, 29, 1449, 8),
    DiyanetHijriMonthStart(2028, 1, 28, 1449, 9),
    DiyanetHijriMonthStart(2028, 2, 26, 1449, 10),
    DiyanetHijriMonthStart(2028, 3, 27, 1449, 11),
    DiyanetHijriMonthStart(2028, 4, 26, 1449, 12),
    // Hicri 1450 (2028 H2 – 2029 H1)
    DiyanetHijriMonthStart(2028, 5, 25, 1450, 1),
    DiyanetHijriMonthStart(2028, 6, 24, 1450, 2),
    DiyanetHijriMonthStart(2028, 7, 23, 1450, 3),
    DiyanetHijriMonthStart(2028, 8, 21, 1450, 4),
    DiyanetHijriMonthStart(2028, 9, 20, 1450, 5),
    DiyanetHijriMonthStart(2028, 10, 19, 1450, 6),
    DiyanetHijriMonthStart(2028, 11, 18, 1450, 7),
    DiyanetHijriMonthStart(2028, 12, 17, 1450, 8),
    DiyanetHijriMonthStart(2029, 1, 16, 1450, 9),
    DiyanetHijriMonthStart(2029, 2, 14, 1450, 10),
    DiyanetHijriMonthStart(2029, 3, 16, 1450, 11),
    DiyanetHijriMonthStart(2029, 4, 15, 1450, 12),
    // Hicri 1451 (2029 H2 – 2030 H1)
    DiyanetHijriMonthStart(2029, 5, 14, 1451, 1),
    DiyanetHijriMonthStart(2029, 6, 13, 1451, 2),
    DiyanetHijriMonthStart(2029, 7, 13, 1451, 3),
    DiyanetHijriMonthStart(2029, 8, 11, 1451, 4),
    DiyanetHijriMonthStart(2029, 9, 10, 1451, 5),
    DiyanetHijriMonthStart(2029, 10, 9, 1451, 6),
    DiyanetHijriMonthStart(2029, 11, 7, 1451, 7),
    DiyanetHijriMonthStart(2029, 12, 7, 1451, 8),
    DiyanetHijriMonthStart(2030, 1, 5, 1451, 9),
    DiyanetHijriMonthStart(2030, 2, 4, 1451, 10),
    DiyanetHijriMonthStart(2030, 3, 5, 1451, 11),
    DiyanetHijriMonthStart(2030, 4, 4, 1451, 12),
    // Hicri 1452 (2030 H2)
    DiyanetHijriMonthStart(2030, 5, 4, 1452, 1),
    DiyanetHijriMonthStart(2030, 6, 2, 1452, 2),
    DiyanetHijriMonthStart(2030, 7, 2, 1452, 3),
    DiyanetHijriMonthStart(2030, 8, 1, 1452, 4),
    DiyanetHijriMonthStart(2030, 8, 30, 1452, 5),
    DiyanetHijriMonthStart(2030, 9, 29, 1452, 6),
    DiyanetHijriMonthStart(2030, 10, 28, 1452, 7),
    DiyanetHijriMonthStart(2030, 11, 26, 1452, 8),
    DiyanetHijriMonthStart(2030, 12, 26, 1452, 9),
  ];

  static bool isInOfficialRange(DateTime date) {
    final target = DateTime.utc(date.year, date.month, date.day);
    return !target.isBefore(_minStart) && target.isBefore(_exclusiveEnd);
  }

  static ({int year, int month, int day})? resolve(DateTime date) {
    final target = DateTime.utc(date.year, date.month, date.day);
    if (target.isBefore(_minStart) || !target.isBefore(_exclusiveEnd)) {
      return null;
    }
    for (int i = _monthStarts.length - 1; i >= 0; i--) {
      final entry = _monthStarts[i];
      final start = entry.utcDate;
      if (!start.isAfter(target)) {
        final day = target.difference(start).inDays + 1;
        return (
          year: entry.hijriYear,
          month: entry.hijriMonth,
          day: day.clamp(1, 30),
        );
      }
    }
    return null;
  }
}
