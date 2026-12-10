package com.akarworks.zikirce.widgets

import android.content.Context
import java.util.Calendar
import java.util.Locale
import kotlin.math.max

object WidgetPrayerScheduleFormatter {

    fun calculateNextPrayer(times: WidgetPrayerTimes): NextPrayerResult {
        val now = Calendar.getInstance()
        val nowMin = now.get(Calendar.HOUR_OF_DAY) * 60 + now.get(Calendar.MINUTE)
        val nowSec = now.get(Calendar.SECOND)
        val nowTotalSec = nowMin * 60 + nowSec

        val prayerList = listOf(
            Pair("İmsak", WidgetPrayerTimesCalculator.parseTimeMinutes(times.imsak)),
            Pair("Güneş", WidgetPrayerTimesCalculator.parseTimeMinutes(times.gunes)),
            Pair("Öğle", WidgetPrayerTimesCalculator.parseTimeMinutes(times.ogle)),
            Pair("İkindi", WidgetPrayerTimesCalculator.parseTimeMinutes(times.ikindi)),
            Pair("Akşam", WidgetPrayerTimesCalculator.parseTimeMinutes(times.aksam)),
            Pair("Yatsı", WidgetPrayerTimesCalculator.parseTimeMinutes(times.yatsi))
        )

        var curIdx = prayerList.size - 1
        var nextIdx = 0
        for (i in prayerList.indices) {
            val curTimeSec = prayerList[i].second * 60
            val nxtTimeSec = prayerList[(i + 1) % prayerList.size].second * 60
            if (i == prayerList.size - 1) {
                if (nowTotalSec >= curTimeSec || nowTotalSec < nxtTimeSec) {
                    curIdx = i
                    nextIdx = 0
                    break
                }
            } else if (nowTotalSec >= curTimeSec && nowTotalSec < nxtTimeSec) {
                curIdx = i
                nextIdx = i + 1
                break
            }
        }

        var curPrayer = prayerList[curIdx]
        var nxtPrayer = prayerList[nextIdx]
        val targetCal = Calendar.getInstance()
        var nxtHour = nxtPrayer.second / 60
        var nxtMinute = nxtPrayer.second % 60
        targetCal.set(Calendar.HOUR_OF_DAY, nxtHour)
        targetCal.set(Calendar.MINUTE, nxtMinute)
        targetCal.set(Calendar.SECOND, 0)
        targetCal.set(Calendar.MILLISECOND, 0)
        if (targetCal.timeInMillis <= now.timeInMillis) {
            targetCal.add(Calendar.DAY_OF_YEAR, 1)
        }

        var remainingMs = targetCal.timeInMillis - now.timeInMillis
        if (remainingMs < 500L) {
            curIdx = nextIdx
            nextIdx = (nextIdx + 1) % prayerList.size
            curPrayer = prayerList[curIdx]
            nxtPrayer = prayerList[nextIdx]
            nxtHour = nxtPrayer.second / 60
            nxtMinute = nxtPrayer.second % 60
            targetCal.set(Calendar.HOUR_OF_DAY, nxtHour)
            targetCal.set(Calendar.MINUTE, nxtMinute)
            targetCal.set(Calendar.SECOND, 0)
            targetCal.set(Calendar.MILLISECOND, 0)
            if (targetCal.timeInMillis <= now.timeInMillis) {
                targetCal.add(Calendar.DAY_OF_YEAR, 1)
            }
            remainingMs = max(0L, targetCal.timeInMillis - now.timeInMillis)
        }

        var startMin = curPrayer.second
        var endMin = nxtPrayer.second
        if (nextIdx == 0 && curIdx == prayerList.size - 1) {
            if (nowMin < startMin) startMin -= 24 * 60 else endMin += 24 * 60
        }

        var totalSec = (endMin - startMin) * 60
        if (totalSec <= 0) totalSec = 1
        var elapsedSec = (nowMin - startMin) * 60 + nowSec
        if (elapsedSec < 0) elapsedSec = 0

        val progress = (elapsedSec.toDouble() / totalSec.toDouble()).coerceIn(0.0, 1.0)
        return NextPrayerResult(
            name = nxtPrayer.first,
            timeStr = String.format(Locale.US, "%02d:%02d", nxtHour, nxtMinute),
            timeMillis = targetCal.timeInMillis,
            remainingMs = max(0L, remainingMs),
            progressPercent = (progress * 100).toInt()
        )
    }

    fun formatRemainingTime(context: Context, remainingMs: Long): String {
        val lang = WidgetDataHelper.getStringPref(context, "AppLanguage", Locale.getDefault().language)
        val isEn = lang.startsWith("en", ignoreCase = true)
        if (remainingMs <= 0L) {
            return if (isEn) "Adhan Time" else "Vakit Girdi"
        }
        val totalMinutes = ((remainingMs / 1000) + 59) / 60
        val hours = totalMinutes / 60
        val minutes = totalMinutes % 60
        return if (hours > 0) {
            if (minutes > 0) {
                if (isEn) "${hours}h ${minutes}m" else "${hours} sa ${minutes} dk"
            } else {
                if (isEn) "${hours}h" else "${hours} sa"
            }
        } else {
            if (isEn) "${minutes}m" else "${minutes} dk"
        }
    }

    fun getLocalizedPrayerName(context: Context, prayerName: String): String {
        val lang = WidgetDataHelper.getStringPref(context, "AppLanguage", Locale.getDefault().language)
        val isEn = lang.startsWith("en", ignoreCase = true)
        val trLocale = Locale("tr", "TR")
        if (isEn) {
            return when (prayerName.lowercase(trLocale)) {
                "imsak", "sabah" -> "Fajr"
                "güneş", "gunes" -> "Sunrise"
                "öğle", "ogle" -> "Dhuhr"
                "ikindi" -> "Asr"
                "akşam", "aksam" -> "Maghrib"
                "yatsı", "yatsi" -> "Isha"
                else -> prayerName
            }
        }
        return when (prayerName.lowercase(trLocale)) {
            "imsak", "sabah" -> "İmsak"
            "güneş", "gunes" -> "Güneş"
            "öğle", "ogle" -> "Öğle"
            "ikindi" -> "İkindi"
            "akşam", "aksam" -> "Akşam"
            "yatsı", "yatsi" -> "Yatsı"
            else -> prayerName
        }
    }

    fun getDirectionalPrayerName(context: Context, prayerName: String): String {
        val lang = WidgetDataHelper.getStringPref(context, "AppLanguage", Locale.getDefault().language)
        val isEn = lang.startsWith("en", ignoreCase = true)
        val trLocale = Locale("tr", "TR")
        if (isEn) {
            return when (prayerName.lowercase(Locale.ROOT)) {
                "imsak", "sabah" -> "TO FAJR"
                "güneş", "gunes" -> "TO SUNRISE"
                "öğle", "ogle" -> "TO DHUHR"
                "ikindi" -> "TO ASR"
                "akşam", "aksam" -> "TO MAGHRIB"
                "yatsı", "yatsi" -> "TO ISHA"
                else -> "TO ${prayerName.uppercase(Locale.ROOT)}"
            }
        }
        return when (prayerName.lowercase(trLocale)) {
            "imsak", "sabah" -> "İMSAĞA"
            "güneş", "gunes" -> "GÜNEŞE"
            "öğle", "ogle" -> "ÖĞLEYE"
            "ikindi" -> "İKİNDİYE"
            "akşam", "aksam" -> "AKŞAMA"
            "yatsı", "yatsi" -> "YATSIYA"
            else -> prayerName.uppercase(trLocale)
        }
    }

    fun getCountdownColorHex(prayerName: String, totalMin: Double, elapsedMin: Double): String {
        val green = "#10B981"
        val orange = "#F59E0B"
        val red = "#EF4444"
        val bordeaux = "#8B0000"
        if (totalMin <= 0) return green

        fun band3(p: Double, t1: Double, t2: Double): String = when {
            p < t1 -> green
            p < t2 -> orange
            else -> red
        }

        return when (prayerName) {
            "İmsak", "Sabah" -> {
                if (elapsedMin >= totalMin - 15) bordeaux
                else if (totalMin - 15 <= 0) bordeaux
                else band3(elapsedMin / (totalMin - 15), 0.333, 0.667)
            }
            "Güneş" -> {
                if (totalMin > 90) {
                    if (elapsedMin < 45 || elapsedMin >= totalMin - 45) bordeaux
                    else band3((elapsedMin - 45) / (totalMin - 90), 0.30, 0.70)
                } else {
                    val p = elapsedMin / totalMin
                    if (p < 0.15 || p > 0.85) bordeaux else band3((p - 0.15) / 0.70, 0.30, 0.70)
                }
            }
            "Öğle" -> {
                val p = elapsedMin / totalMin
                when {
                    p < 0.40 -> green
                    p < 0.70 -> orange
                    p < 0.90 -> red
                    else -> bordeaux
                }
            }
            "İkindi" -> {
                if (totalMin > 45) {
                    if (elapsedMin >= totalMin - 45) bordeaux else band3(elapsedMin / (totalMin - 45), 0.40, 0.75)
                } else {
                    val p = elapsedMin / totalMin
                    if (p >= 0.85) bordeaux else band3(p / 0.85, 0.40, 0.75)
                }
            }
            "Akşam" -> {
                if (totalMin > 40) {
                    if (elapsedMin >= totalMin - 10) bordeaux
                    else if (elapsedMin < 30) green
                    else if (elapsedMin < totalMin - 30) orange
                    else red
                } else {
                    val p = elapsedMin / totalMin
                    if (p >= 0.90) bordeaux else band3(p, 0.30, 0.75)
                }
            }
            "Yatsı" -> {
                if (totalMin > 45) {
                    if (elapsedMin >= totalMin - 45) bordeaux else band3(elapsedMin / (totalMin - 45), 0.333, 0.667)
                } else {
                    val p = elapsedMin / totalMin
                    if (p >= 0.85) bordeaux else band3(p / 0.85, 0.333, 0.667)
                }
            }
            else -> green
        }
    }
}
