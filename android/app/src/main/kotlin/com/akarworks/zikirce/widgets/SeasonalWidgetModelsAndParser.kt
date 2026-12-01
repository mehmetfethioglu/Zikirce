package com.akarworks.zikirce.widgets

import android.content.Context
import android.graphics.*
import android.text.TextPaint
import android.text.TextUtils
import android.util.Log
import org.json.JSONArray
import org.json.JSONObject

data class ImsakiyeRowItem(
    val label: String,
    val shortDate: String,
    val dayTag: String,
    val imsak: String,
    val gunes: String,
    val ogle: String,
    val ikindi: String,
    val aksam: String,
    val yatsi: String,
    val isToday: Boolean,
    val isKadir: Boolean
)

data class HijriAnchorItem(
    val tag: String,
    val gd: String,
    val imsak: String,
    val aksam: String,
    val isToday: Boolean
)

data class HijriMonthScheduleData(
    val monthName: String,
    val year: Int,
    val currentDay: Int,
    val totalDays: Int,
    val progressPct: Int,
    val rollingDays: List<ImsakiyeRowItem>,
    val anchors: List<HijriAnchorItem>
)

data class UpcomingReligiousDayItem(
    val emoji: String,
    val title: String,
    val shortDate: String,
    val hijriLabel: String,
    val daysLeft: Int,
    val isTonight: Boolean
)

data class SeasonalImsakiyeWidgetData(
    val ramadanActive: Boolean,
    val ramadanCurrentDay: Int,
    val ramadanTotalDays: Int,
    val ramadanDayLabel: String,
    val threeDayRows: List<ImsakiyeRowItem>,
    val hijriSchedule: HijriMonthScheduleData
)

data class SeasonalReligiousDaysWidgetData(
    val threeMonthsActive: Boolean,
    val stageIndex: Int,
    val threeMonthsProgress: Int,
    val threeMonthsLabel: String,
    val voluntaryFastCount: Int,
    val upcomingDays: List<UpcomingReligiousDayItem>
)

object SeasonalWidgetDataParser {
    private const val TAG = "SeasonalWidgetParser"

    fun parseThreeDayRows(jsonStr: String, cached: WidgetPrayerTimes): List<ImsakiyeRowItem> {
        val list = mutableListOf<ImsakiyeRowItem>()
        if (jsonStr.isNotEmpty()) {
            try {
                val arr = JSONArray(jsonStr)
                for (i in 0 until arr.length().coerceAtMost(3)) {
                    val o = arr.getJSONObject(i)
                    list.add(
                        ImsakiyeRowItem(
                            label = o.optString("label"),
                            shortDate = o.optString("shortDate"),
                            dayTag = o.optString("dayTag"),
                            imsak = o.optString("imsak", cached.imsak),
                            gunes = o.optString("gunes", cached.gunes),
                            ogle = o.optString("ogle", cached.ogle),
                            ikindi = o.optString("ikindi", cached.ikindi),
                            aksam = o.optString("aksam", cached.aksam),
                            yatsi = o.optString("yatsi", cached.yatsi),
                            isToday = o.optBoolean("isToday", i == 0),
                            isKadir = o.optBoolean("isKadir", false)
                        )
                    )
                }
            } catch (e: Exception) {
                Log.w(TAG, "parseThreeDayRows error", e)
            }
        }
        if (list.isNotEmpty()) return list
        val tags = listOf("Bugün", "Yarın", "Ertesi")
        return List(3) { i ->
            ImsakiyeRowItem(
                label = "${i + 1}. Gün",
                shortDate = "-",
                dayTag = tags[i],
                imsak = cached.imsak,
                gunes = cached.gunes,
                ogle = cached.ogle,
                ikindi = cached.ikindi,
                aksam = cached.aksam,
                yatsi = cached.yatsi,
                isToday = i == 0,
                isKadir = false
            )
        }
    }

    fun parseHijriSchedule(
        jsonStr: String,
        cached: WidgetPrayerTimes,
        fallbackRows: List<ImsakiyeRowItem>
    ): HijriMonthScheduleData {
        if (jsonStr.isNotEmpty()) {
            try {
                val root = JSONObject(jsonStr)
                val rolling = parseRollingRows(root.optJSONArray("rollingDays"), cached, fallbackRows)
                val anchors = parseAnchors(root.optJSONArray("milestones"), cached)
                val hCur = root.optInt("currentDay", 1).coerceIn(1, 30)
                val hTot = root.optInt("totalDays", 29).coerceIn(29, 30)
                return HijriMonthScheduleData(
                    monthName = root.optString("monthName", cached.hijriMonth.ifEmpty { "Hicri Ay" }),
                    year = root.optInt("year", 1448),
                    currentDay = hCur,
                    totalDays = hTot,
                    progressPct = root.optInt("progressPct", (hCur * 100) / hTot),
                    rollingDays = rolling,
                    anchors = anchors
                )
            } catch (e: Exception) {
                Log.w(TAG, "parseHijriSchedule error", e)
            }
        }
        val hijri = WidgetDataHelper.calculateHijri()
        val curDay = hijri.first.toIntOrNull()?.coerceIn(1, 30) ?: 15
        return HijriMonthScheduleData(
            monthName = hijri.second,
            year = hijri.third.toIntOrNull() ?: 1448,
            currentDay = curDay,
            totalDays = 29,
            progressPct = (curDay * 100) / 29,
            rollingDays = fallbackRows,
            anchors = listOf(
                HijriAnchorItem("Ay Başı (1.)", "-", cached.imsak, cached.aksam, false),
                HijriAnchorItem("Ortası (15.)", "-", cached.imsak, cached.aksam, false),
                HijriAnchorItem("Ay Sonu (29.)", "-", cached.imsak, cached.aksam, false)
            )
        )
    }

    private fun parseRollingRows(
        arr: JSONArray?,
        cached: WidgetPrayerTimes,
        fallbackRows: List<ImsakiyeRowItem>
    ): List<ImsakiyeRowItem> {
        if (arr == null) return fallbackRows
        val list = mutableListOf<ImsakiyeRowItem>()
        for (i in 0 until arr.length().coerceAtMost(3)) {
            val o = arr.getJSONObject(i)
            list.add(
                ImsakiyeRowItem(
                    label = "${o.optInt("hd", i + 1)} ${o.optString("monthShort")}",
                    shortDate = o.optString("gd"),
                    dayTag = o.optString("dayTag"),
                    imsak = o.optString("im", cached.imsak),
                    gunes = cached.gunes,
                    ogle = o.optString("og", cached.ogle),
                    ikindi = o.optString("ik", cached.ikindi),
                    aksam = o.optString("ak", cached.aksam),
                    yatsi = o.optString("ya", cached.yatsi),
                    isToday = o.optBoolean("isToday", i == 0),
                    isKadir = false
                )
            )
        }
        return if (list.isNotEmpty()) list else fallbackRows
    }

    private fun parseAnchors(arr: JSONArray?, cached: WidgetPrayerTimes): List<HijriAnchorItem> {
        if (arr == null) return emptyList()
        val anchors = mutableListOf<HijriAnchorItem>()
        for (i in 0 until arr.length().coerceAtMost(3)) {
            val o = arr.getJSONObject(i)
            anchors.add(
                HijriAnchorItem(
                    tag = o.optString("tag"),
                    gd = o.optString("gd"),
                    imsak = o.optString("im", cached.imsak),
                    aksam = o.optString("ak", cached.aksam),
                    isToday = o.optBoolean("isToday", false)
                )
            )
        }
        return anchors
    }

    fun parseUpcomingReligiousDays(context: Context, jsonStr: String): List<UpcomingReligiousDayItem> {
        val list = mutableListOf<UpcomingReligiousDayItem>()
        if (jsonStr.isNotEmpty()) {
            try {
                val arr = JSONArray(jsonStr)
                for (i in 0 until arr.length().coerceAtMost(3)) {
                    val o = arr.getJSONObject(i)
                    list.add(
                        UpcomingReligiousDayItem(
                            emoji = o.optString("emoji", "✨"),
                            title = o.optString("title", "Mübarek Gün"),
                            shortDate = o.optString("shortDate", ""),
                            hijriLabel = o.optString("hijriLabel", ""),
                            daysLeft = o.optInt("daysLeft", 0),
                            isTonight = o.optBoolean("isTonight", false)
                        )
                    )
                }
            } catch (e: Exception) {
                Log.w(TAG, "parseUpcomingReligiousDays error", e)
            }
        }
        if (list.isNotEmpty()) return list
        return listOf(
            UpcomingReligiousDayItem(
                emoji = WidgetDataHelper.getStringPref(context, "NextSpecialDayEmoji", "✨"),
                title = WidgetDataHelper.getStringPref(context, "NextSpecialDayTitle", "Mübarek Gün"),
                shortDate = WidgetDataHelper.getStringPref(context, "NextSpecialDayDate", ""),
                hijriLabel = WidgetDataHelper.getStringPref(context, "HijriDisplayDate", ""),
                daysLeft = WidgetDataHelper.getIntPref(context, "NextSpecialDayDaysLeft", 0),
                isTonight = false
            )
        )
    }

    fun ellipsize(text: String, paint: TextPaint, maxW: Float): String {
        return TextUtils.ellipsize(text, paint, maxW, TextUtils.TruncateAt.END).toString()
    }
}
