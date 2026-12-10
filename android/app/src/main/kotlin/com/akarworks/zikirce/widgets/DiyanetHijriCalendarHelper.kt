package com.akarworks.zikirce.widgets

import java.util.Calendar
import kotlin.math.floor

/**
 * 2025–2030 Diyanet İşleri Başkanlığı resmi Hicri ay başlangıç tablosu (SSOT).
 * Resmi aralık dışındaki tarihler için astronomik formüle düşer.
 */
object DiyanetHijriCalendarHelper {

    private val hijriMonthNamesTr = arrayOf(
        "Muharrem", "Safer", "Rebiülevvel", "Rebiülahir",
        "Cemaziyelevvel", "Cemaziyelahir", "Recep", "Şaban",
        "Ramazan", "Şevval", "Zilkade", "Zilhicce"
    )

    // Her kayıt: [gregYear, gregMonth, gregDay, hijriYear, hijriMonth]
    private val monthStarts: Array<IntArray> = arrayOf(
        // Hicri 1446 (2025 H1)
        intArrayOf(2025, 1, 1, 1446, 7),
        intArrayOf(2025, 1, 31, 1446, 8),
        intArrayOf(2025, 3, 1, 1446, 9),
        intArrayOf(2025, 3, 30, 1446, 10),
        intArrayOf(2025, 4, 29, 1446, 11),
        intArrayOf(2025, 5, 28, 1446, 12),
        // Hicri 1447 (2025 H2 – 2026 H1)
        intArrayOf(2025, 6, 26, 1447, 1),
        intArrayOf(2025, 7, 26, 1447, 2),
        intArrayOf(2025, 8, 24, 1447, 3),
        intArrayOf(2025, 9, 23, 1447, 4),
        intArrayOf(2025, 10, 23, 1447, 5),
        intArrayOf(2025, 11, 21, 1447, 6),
        intArrayOf(2025, 12, 21, 1447, 7),
        intArrayOf(2026, 1, 20, 1447, 8),
        intArrayOf(2026, 2, 19, 1447, 9),
        intArrayOf(2026, 3, 20, 1447, 10),
        intArrayOf(2026, 4, 18, 1447, 11),
        intArrayOf(2026, 5, 18, 1447, 12),
        // Hicri 1448 (2026 H2 – 2027 H1)
        intArrayOf(2026, 6, 16, 1448, 1),
        intArrayOf(2026, 7, 15, 1448, 2),
        intArrayOf(2026, 8, 14, 1448, 3),
        intArrayOf(2026, 9, 12, 1448, 4),
        intArrayOf(2026, 10, 12, 1448, 5),
        intArrayOf(2026, 11, 10, 1448, 6),
        intArrayOf(2026, 12, 10, 1448, 7),
        intArrayOf(2027, 1, 9, 1448, 8),
        intArrayOf(2027, 2, 8, 1448, 9),
        intArrayOf(2027, 3, 9, 1448, 10),
        intArrayOf(2027, 4, 8, 1448, 11),
        intArrayOf(2027, 5, 7, 1448, 12),
        // Hicri 1449 (2027 H2 – 2028 H1)
        intArrayOf(2027, 6, 6, 1449, 1),
        intArrayOf(2027, 7, 5, 1449, 2),
        intArrayOf(2027, 8, 3, 1449, 3),
        intArrayOf(2027, 9, 2, 1449, 4),
        intArrayOf(2027, 10, 1, 1449, 5),
        intArrayOf(2027, 10, 31, 1449, 6),
        intArrayOf(2027, 11, 29, 1449, 7),
        intArrayOf(2027, 12, 29, 1449, 8),
        intArrayOf(2028, 1, 28, 1449, 9),
        intArrayOf(2028, 2, 26, 1449, 10),
        intArrayOf(2028, 3, 27, 1449, 11),
        intArrayOf(2028, 4, 26, 1449, 12),
        // Hicri 1450 (2028 H2 – 2029 H1)
        intArrayOf(2028, 5, 25, 1450, 1),
        intArrayOf(2028, 6, 24, 1450, 2),
        intArrayOf(2028, 7, 23, 1450, 3),
        intArrayOf(2028, 8, 21, 1450, 4),
        intArrayOf(2028, 9, 20, 1450, 5),
        intArrayOf(2028, 10, 19, 1450, 6),
        intArrayOf(2028, 11, 18, 1450, 7),
        intArrayOf(2028, 12, 17, 1450, 8),
        intArrayOf(2029, 1, 16, 1450, 9),
        intArrayOf(2029, 2, 14, 1450, 10),
        intArrayOf(2029, 3, 16, 1450, 11),
        intArrayOf(2029, 4, 15, 1450, 12),
        // Hicri 1451 (2029 H2 – 2030 H1)
        intArrayOf(2029, 5, 14, 1451, 1),
        intArrayOf(2029, 6, 13, 1451, 2),
        intArrayOf(2029, 7, 13, 1451, 3),
        intArrayOf(2029, 8, 11, 1451, 4),
        intArrayOf(2029, 9, 10, 1451, 5),
        intArrayOf(2029, 10, 9, 1451, 6),
        intArrayOf(2029, 11, 7, 1451, 7),
        intArrayOf(2029, 12, 7, 1451, 8),
        intArrayOf(2030, 1, 5, 1451, 9),
        intArrayOf(2030, 2, 4, 1451, 10),
        intArrayOf(2030, 3, 5, 1451, 11),
        intArrayOf(2030, 4, 4, 1451, 12),
        // Hicri 1452 (2030 H2)
        intArrayOf(2030, 5, 4, 1452, 1),
        intArrayOf(2030, 6, 2, 1452, 2),
        intArrayOf(2030, 7, 2, 1452, 3),
        intArrayOf(2030, 8, 1, 1452, 4),
        intArrayOf(2030, 8, 30, 1452, 5),
        intArrayOf(2030, 9, 29, 1452, 6),
        intArrayOf(2030, 10, 28, 1452, 7),
        intArrayOf(2030, 11, 26, 1452, 8),
        intArrayOf(2030, 12, 26, 1452, 9)
    )

    private val minJdn = julianDayNumber(2025, 1, 1)
    private val exclusiveMaxJdn = julianDayNumber(2031, 1, 25)

    private fun julianDayNumber(year: Int, month: Int, day: Int): Int {
        val a = (14 - month) / 12
        val y = year + 4800 - a
        val m = month + 12 * a - 3
        return day + (153 * m + 2) / 5 + 365 * y + y / 4 - y / 100 + y / 400 - 32045
    }

    private fun shiftedJdn(cal: Calendar, offsetDays: Int): Int {
        val baseJdn = julianDayNumber(
            cal.get(Calendar.YEAR),
            cal.get(Calendar.MONTH) + 1,
            cal.get(Calendar.DAY_OF_MONTH)
        )
        return baseJdn + offsetDays.coerceIn(-1, 1)
    }

    fun isInOfficialRange(cal: Calendar = Calendar.getInstance(), offsetDays: Int = 0): Boolean {
        val jdn = shiftedJdn(cal, offsetDays)
        return jdn in minJdn until exclusiveMaxJdn
    }

    fun calculateHijri(
        cal: Calendar = Calendar.getInstance(),
        offsetDays: Int = 0
    ): Triple<String, String, String> {
        val targetJdn = shiftedJdn(cal, offsetDays)
        if (targetJdn in minJdn until exclusiveMaxJdn) {
            for (i in monthStarts.indices.reversed()) {
                val entry = monthStarts[i]
                val startJdn = julianDayNumber(entry[0], entry[1], entry[2])
                if (startJdn <= targetJdn) {
                    val hDay = (targetJdn - startJdn + 1).coerceIn(1, 30)
                    val monthName = hijriMonthNamesTr[(entry[4] - 1).coerceIn(0, 11)]
                    return Triple(hDay.toString(), monthName, entry[3].toString())
                }
            }
        }
        return calculateFallbackHijri(cal, offsetDays)
    }

    private fun calculateFallbackHijri(
        cal: Calendar,
        offsetDays: Int
    ): Triple<String, String, String> {
        val shifted = (cal.clone() as Calendar).apply {
            if (offsetDays != 0) add(Calendar.DAY_OF_MONTH, offsetDays)
        }
        var y = shifted.get(Calendar.YEAR)
        var m = shifted.get(Calendar.MONTH) + 1
        val d = shifted.get(Calendar.DAY_OF_MONTH)
        if (m < 3) {
            y -= 1
            m += 12
        }
        val a = floor(y / 100.0)
        val b = 2.0 - a + floor(a / 4.0)
        var jd = floor(365.25 * (y + 4716)) + floor(30.6001 * (m + 1)) + d + b - 1524.5
        jd = floor(jd) + 0.5
        var l = jd - 1948440.0 + 10632.0
        val n = floor((l - 1.0) / 10631.0)
        l = l - 10631.0 * n + 354.0
        val j = floor((10985.0 - l) / 5316.0) * floor((50.0 * l) / 17719.0) +
            floor(l / 5670.0) * floor((43.0 * l) / 15238.0)
        l = l - floor((30.0 - j) / 15.0) * floor((17719.0 * j) / 50.0) -
            floor(j / 16.0) * floor((15238.0 * j) / 43.0) + 29.0
        val hMonth = floor((24.0 * l) / 709.0).toInt().coerceIn(1, 12)
        val hDay = (l - floor((709.0 * hMonth) / 24.0)).toInt().coerceIn(1, 30)
        val hYear = (30 * n + j - 30).toInt()
        return Triple(hDay.toString(), hijriMonthNamesTr[hMonth - 1], hYear.toString())
    }
}
