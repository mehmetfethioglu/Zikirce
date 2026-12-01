import 'dart:math';
import 'package:flutter/material.dart';

class AnnualHeatmapPainter extends CustomPainter {
  final Map<String, int> contributionData;
  final Set<String> shieldedDates;
  final bool isDark;
  final bool isTurkish;
  final DateTime? selectedDate;
  final double step;
  final double startX;
  final double startY;

  AnnualHeatmapPainter({
    required this.contributionData,
    required this.shieldedDates,
    required this.isDark,
    required this.isTurkish,
    required this.selectedDate,
    required this.step,
    required this.startX,
    required this.startY,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final now = DateTime.now();
    final startOfYear = DateTime(now.year, 1, 1);
    final boxSize = max(2.0, step - 1.2);
    final cornerRadius = (boxSize * 0.22).clamp(1.5, 3.5);
    final labelColor =
        isDark ? const Color(0xFFAEAEB2) : const Color(0xFF8E8E93);

    _paintMonthHeaders(canvas, labelColor);
    final maxCount = contributionData.values.isNotEmpty
        ? contributionData.values.reduce(max)
        : 0;
    _paintDayCells(
      canvas,
      nowYear: now.year,
      startOfYear: startOfYear,
      boxSize: boxSize,
      cornerRadius: cornerRadius,
      maxCount: maxCount,
    );
  }

  void _paintMonthHeaders(Canvas canvas, Color labelColor) {
    final labelFontSize = (step * 0.62).clamp(7.5, 10.5);
    final textPainter = TextPainter(textDirection: TextDirection.ltr);
    for (var m = 1; m <= 12; m++) {
      final monthLabel = _monthAbbreviation(m, isTurkish);
      final labelX = startX + ((m - 1) * 3) * step;
      textPainter.text = TextSpan(
        text: monthLabel,
        style: TextStyle(
          color: labelColor,
          fontSize: labelFontSize,
          fontWeight: FontWeight.w600,
        ),
      );
      textPainter.layout();
      textPainter.paint(canvas, Offset(labelX, startY - labelFontSize - 4));
    }
  }

  void _paintDayCells(
    Canvas canvas, {
    required int nowYear,
    required DateTime startOfYear,
    required double boxSize,
    required double cornerRadius,
    required int maxCount,
  }) {
    final cellPaint = Paint()..style = PaintingStyle.fill;
    final strokePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = const Color(0xFFD4A574);

    for (var col = 0; col < 37; col++) {
      for (var row = 0; row < 10; row++) {
        final date = startOfYear.add(Duration(days: col * 10 + row));
        if (date.year != nowYear) continue;

        final dateKey =
            '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
        final count = contributionData[dateKey] ?? 0;
        final isShielded = shieldedDates.contains(dateKey);
        cellPaint.color = _resolveCellColor(
          day: date.day,
          count: count,
          isShielded: isShielded,
          maxCount: maxCount,
        );

        final rrect = RRect.fromRectAndRadius(
          Rect.fromLTWH(
            startX + col * step,
            startY + row * step,
            boxSize,
            boxSize,
          ),
          Radius.circular(cornerRadius),
        );
        canvas.drawRRect(rrect, cellPaint);

        if (selectedDate != null &&
            selectedDate!.year == date.year &&
            selectedDate!.month == date.month &&
            selectedDate!.day == date.day) {
          canvas.drawRRect(rrect, strokePaint);
        }
      }
    }
  }

  Color _resolveCellColor({
    required int day,
    required int count,
    required bool isShielded,
    required int maxCount,
  }) {
    final emptyColor =
        isDark ? const Color(0xFF161B22) : const Color(0xFFEBEDF0);
    final level1 = isDark ? const Color(0xFF0E4429) : const Color(0xFF9BE9A8);
    final level2 = isDark ? const Color(0xFF006D32) : const Color(0xFF40C463);
    final level3 = isDark ? const Color(0xFF26A641) : const Color(0xFF30A14E);
    final level4 = isDark ? const Color(0xFF39D353) : const Color(0xFF216E39);
    final shieldColor =
        isDark ? const Color(0xFF0284C7) : const Color(0xFF38BDF8);
    final shieldBright =
        isDark ? const Color(0xFF38BDF8) : const Color(0xFF0284C7);
    final brightYellow =
        isDark ? const Color(0xFFFFD700) : const Color(0xFFEAB308);
    final paleYellow =
        isDark ? const Color(0xFF3E3A1A) : const Color(0xFFFEF9C3);

    if (day == 1) {
      return count > 0 ? brightYellow : (isShielded ? shieldBright : paleYellow);
    }
    if (isShielded && count == 0) return shieldColor;
    if (count <= 0) return emptyColor;
    if (maxCount <= 30) {
      if (count <= 3) return level1;
      if (count <= 10) return level2;
      if (count <= 30) return level3;
      return level4;
    }
    final ratio = count / maxCount;
    if (ratio <= 0.25) return level1;
    if (ratio <= 0.50) return level2;
    if (ratio <= 0.75) return level3;
    return level4;
  }

  static String _monthAbbreviation(int month, bool isTr) {
    const tr = [
      '',
      'Oca',
      'Şub',
      'Mar',
      'Nis',
      'May',
      'Haz',
      'Tem',
      'Ağu',
      'Eyl',
      'Eki',
      'Kas',
      'Ara',
    ];
    const en = [
      '',
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    if (month < 1 || month > 12) return '';
    return isTr ? tr[month] : en[month];
  }

  @override
  bool shouldRepaint(covariant AnnualHeatmapPainter oldDelegate) {
    return oldDelegate.contributionData != contributionData ||
        oldDelegate.shieldedDates != shieldedDates ||
        oldDelegate.isDark != isDark ||
        oldDelegate.isTurkish != isTurkish ||
        oldDelegate.selectedDate != selectedDate ||
        oldDelegate.step != step ||
        oldDelegate.startX != startX ||
        oldDelegate.startY != startY;
  }
}
