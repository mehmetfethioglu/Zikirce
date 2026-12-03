package com.akarworks.zikirce.widgets

import android.graphics.*
import android.util.Log
import org.json.JSONObject

data class FullMonthImsakiyeDay(
    val day: Int,
    val shortDate: String,
    val weekday: String,
    val imsak: String,
    val gunes: String,
    val ogle: String,
    val ikindi: String,
    val aksam: String,
    val yatsi: String,
    val isToday: Boolean,
    val isFriday: Boolean,
    val isKadir: Boolean,
    val isEyyam: Boolean
)

data class FullMonthImsakiyeData(
    val isRamadan: Boolean,
    val title: String,
    val hijriYear: Int,
    val monthName: String,
    val currentDay: Int,
    val totalDays: Int,
    val kadirDateStr: String,
    val startDate: String,
    val endDate: String,
    val days: List<FullMonthImsakiyeDay>
)

private data class ImsakiyePalette(
    val bg: Int,
    val rowEven: Int,
    val rowOdd: Int,
    val headerText: Int,
    val hairline: Int,
    val primary: Int,
    val imsak: Int,
    val aksam: Int,
    val muted: Int,
    val todayFill: Int,
    val todayStroke: Int,
    val todayHasStroke: Boolean,
    val todayPrimary: Int,
    val todaySecondary: Int,
    val todayHighlight: Int,
    val fridayFill: Int,
    val kadirFill: Int,
    val kadirAccent: Int,
    val eyyamAccent: Int
)

object TraditionalImsakiyeCanvasRenderer {
    private const val TAG = "ModernImsakiyeCanvas"
    private const val TODAY_HEIGHT_WEIGHT = 1.65f

    private fun palette(isDark: Boolean): ImsakiyePalette = if (isDark) {
        ImsakiyePalette(
            bg = Color.parseColor("#000000"),
            rowEven = Color.parseColor("#000000"),
            rowOdd = Color.parseColor("#121212"),
            headerText = Color.parseColor("#888888"),
            hairline = Color.parseColor("#2C2C2E"),
            primary = Color.parseColor("#FFFFFF"),
            imsak = Color.parseColor("#FAD26B"),
            aksam = Color.parseColor("#D4AF37"),
            muted = Color.parseColor("#A1A1AA"),
            todayFill = Color.parseColor("#1C1C1E"),
            todayStroke = Color.parseColor("#FAD26B"),
            todayHasStroke = true,
            todayPrimary = Color.parseColor("#FFFFFF"),
            todaySecondary = Color.parseColor("#D4AF37"),
            todayHighlight = Color.parseColor("#FAD26B"),
            fridayFill = Color.parseColor("#0D0D0D"),
            kadirFill = Color.parseColor("#1C160A"),
            kadirAccent = Color.parseColor("#FAD26B"),
            eyyamAccent = Color.parseColor("#F7D15A")
        )
    } else {
        ImsakiyePalette(
            bg = Color.parseColor("#ECF3F0"),
            rowEven = Color.parseColor("#FFFFFF"),
            rowOdd = Color.parseColor("#F4F8F6"),
            headerText = Color.parseColor("#506861"),
            hairline = Color.parseColor("#D8E5E1"),
            primary = Color.parseColor("#1E2B27"),
            imsak = Color.parseColor("#236B56"),
            aksam = Color.parseColor("#3B7E6F"),
            muted = Color.parseColor("#506861"),
            todayFill = Color.parseColor("#236B56"),
            todayStroke = Color.parseColor("#1B5443"),
            todayHasStroke = false,
            todayPrimary = Color.WHITE,
            todaySecondary = Color.parseColor("#D7EFE6"),
            todayHighlight = Color.WHITE,
            fridayFill = Color.parseColor("#E0EBE7"),
            kadirFill = Color.parseColor("#FEF7E6"),
            kadirAccent = Color.parseColor("#B45309"),
            eyyamAccent = Color.parseColor("#236B56")
        )
    }

    fun parseFullMonthImsakiye(
        jsonStr: String,
        cached: WidgetPrayerTimes,
        ramadanActive: Boolean,
        ramadanCur: Int,
        ramadanTot: Int
    ): FullMonthImsakiyeData {
        if (jsonStr.isNotEmpty()) {
            try {
                val root = JSONObject(jsonStr)
                val arr = root.optJSONArray("days")
                val list = mutableListOf<FullMonthImsakiyeDay>()
                if (arr != null) {
                    for (i in 0 until arr.length().coerceAtMost(30)) {
                        val o = arr.getJSONObject(i)
                        list.add(
                            FullMonthImsakiyeDay(
                                day = o.optInt("d", i + 1),
                                shortDate = o.optString("gd", ""),
                                weekday = o.optString("wd", ""),
                                imsak = o.optString("im", cached.imsak),
                                gunes = o.optString("gn", cached.gunes),
                                ogle = o.optString("og", cached.ogle),
                                ikindi = o.optString("ik", cached.ikindi),
                                aksam = o.optString("ak", cached.aksam),
                                yatsi = o.optString("ya", cached.yatsi),
                                isToday = o.optBoolean("today", false),
                                isFriday = o.optBoolean("fri", false),
                                isKadir = o.optBoolean("kadir", false),
                                isEyyam = o.optBoolean("eyyam", false)
                            )
                        )
                    }
                }
                if (list.isNotEmpty()) {
                    return FullMonthImsakiyeData(
                        isRamadan = root.optBoolean("isRamadan", ramadanActive),
                        title = root.optString("title", "İmsakiye"),
                        hijriYear = root.optInt("hijriYear", 1448),
                        monthName = root.optString("monthName", "Ramazan"),
                        currentDay = root.optInt("currentDay", ramadanCur),
                        totalDays = root.optInt("totalDays", list.size),
                        kadirDateStr = root.optString("kadirDateStr", ""),
                        startDate = root.optString("startDate", ""),
                        endDate = root.optString("endDate", ""),
                        days = list
                    )
                }
            } catch (e: Exception) {
                Log.w(TAG, "parseFullMonthImsakiye error", e)
            }
        }
        return buildFallbackMonth(cached, ramadanActive, ramadanCur, ramadanTot)
    }

    private fun buildFallbackMonth(
        cached: WidgetPrayerTimes,
        ramadanActive: Boolean,
        ramadanCur: Int,
        ramadanTot: Int
    ): FullMonthImsakiyeData {
        val hijri = WidgetDataHelper.calculateHijri()
        val tot = if (ramadanActive) ramadanTot.coerceIn(29, 30) else 29
        val cur = if (ramadanActive) {
            ramadanCur.coerceIn(1, tot)
        } else {
            hijri.first.toIntOrNull()?.coerceIn(1, tot) ?: 1
        }
        val mName = if (ramadanActive) "Ramazan" else hijri.second
        val days = List(tot) { i ->
            val d = i + 1
            FullMonthImsakiyeDay(
                day = d,
                shortDate = "$d ${mName.take(3)}",
                weekday = if (d % 7 == 0) "Cum" else "",
                imsak = cached.imsak,
                gunes = cached.gunes,
                ogle = cached.ogle,
                ikindi = cached.ikindi,
                aksam = cached.aksam,
                yatsi = cached.yatsi,
                isToday = d == cur,
                isFriday = d % 7 == 0,
                isKadir = ramadanActive && d == 27,
                isEyyam = !ramadanActive && (d in 13..15)
            )
        }
        return FullMonthImsakiyeData(
            isRamadan = ramadanActive,
            title = if (ramadanActive) "Ramazan İmsakiyesi" else "$mName İmsakiyesi",
            hijriYear = hijri.third.toIntOrNull() ?: 1448,
            monthName = mName,
            currentDay = cur,
            totalDays = tot,
            kadirDateStr = "",
            startDate = "",
            endDate = "",
            days = days
        )
    }

    fun drawTraditionalImsakiyeBitmap(
        data: FullMonthImsakiyeData,
        isDark: Boolean,
        targetWidth: Int = 640,
        targetHeight: Int = 1040,
        bodyHeightDp: Float = 420f
    ): Bitmap? {
        return try {
            val w = targetWidth.coerceIn(560, 640)
            val h = targetHeight.coerceIn(640, 1140)
            val pal = palette(isDark)
            val bitmap = Bitmap.createBitmap(w, h, Bitmap.Config.RGB_565)
            val canvas = Canvas(bitmap)
            canvas.drawColor(pal.bg)
            drawColumnHeaders(canvas, w, data.isRamadan, pal)
            val visibleRows = selectVisibleRows(data.days, bodyHeightDp)
            drawTimetableRows(canvas, w, h, visibleRows, pal)
            drawMinimalFooter(canvas, w, h, data, pal)
            bitmap
        } catch (e: Exception) {
            Log.w(TAG, "drawTraditionalImsakiyeBitmap error", e)
            null
        }
    }

    private fun selectVisibleRows(
        allDays: List<FullMonthImsakiyeDay>,
        bodyHeightDp: Float
    ): List<FullMonthImsakiyeDay> {
        val capped = allDays.take(30)
        if (capped.isEmpty()) return capped
        if (bodyHeightDp >= 355f) return capped
        val windowSize = (bodyHeightDp / 24f).toInt().coerceIn(7, 16)
        if (capped.size <= windowSize) return capped
        val todayIdx = capped.indexOfFirst { it.isToday }.let { if (it >= 0) it else 0 }
        val halfBefore = windowSize / 3
        val start = (todayIdx - halfBefore).coerceIn(0, capped.size - windowSize)
        return capped.subList(start, start + windowSize)
    }

    private fun computeColCenters(w: Int): FloatArray {
        val fw = w.toFloat()
        return floatArrayOf(
            fw * 0.045f,
            fw * 0.088f,
            fw * 0.312f,
            fw * 0.436f,
            fw * 0.560f,
            fw * 0.684f,
            fw * 0.810f,
            fw * 0.936f
        )
    }

    private fun drawColumnHeaders(
        canvas: Canvas,
        w: Int,
        isRamadan: Boolean,
        pal: ImsakiyePalette
    ) {
        val xs = computeColCenters(w)
        val headerP = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = pal.headerText
            textSize = 15.5f
            isFakeBoldText = true
            typeface = Typeface.create("sans-serif-condensed", Typeface.BOLD)
            textAlign = Paint.Align.CENTER
        }
        val labels = listOf(
            "GÜN",
            "TARİH",
            "İMSAK",
            "GÜNEŞ",
            "ÖĞLE",
            "İKİNDİ",
            if (isRamadan) "İFTAR" else "AKŞAM",
            "YATSI"
        )
        labels.forEachIndexed { idx, s ->
            headerP.textAlign = if (idx == 1) Paint.Align.LEFT else Paint.Align.CENTER
            canvas.drawText(s, xs[idx], 23f, headerP)
        }
        val rule = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            strokeWidth = 1.2f
            color = pal.hairline
        }
        canvas.drawLine(6f, 33f, w - 6f, 33f, rule)
    }

    private fun drawTimetableRows(
        canvas: Canvas,
        w: Int,
        h: Int,
        rows: List<FullMonthImsakiyeDay>,
        pal: ImsakiyePalette
    ) {
        if (rows.isEmpty()) return

        val topY = 38f
        val botY = (h - 30f).coerceAtLeast(topY + 320f)
        val totalWeight = rows.sumOf { if (it.isToday) TODAY_HEIGHT_WEIGHT.toDouble() else 1.0 }.toFloat()
        val unitH = (botY - topY) / totalWeight.coerceAtLeast(1f)
        val xs = computeColCenters(w)

        val hairline = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            strokeWidth = 0.8f
            color = pal.hairline
        }
        val baseType = Typeface.create("sans-serif-condensed", Typeface.NORMAL)
        val boldType = Typeface.create("sans-serif-condensed", Typeface.BOLD)

        val dayP = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            typeface = boldType
            textAlign = Paint.Align.CENTER
        }
        val dateP = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            typeface = baseType
            textAlign = Paint.Align.LEFT
        }
        val timeP = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            fontFeatureSettings = "tnum"
            textAlign = Paint.Align.CENTER
        }

        var curTop = topY
        rows.forEachIndexed { idx, r ->
            val rowH = unitH * (if (r.isToday) TODAY_HEIGHT_WEIGHT else 1.0f)
            val bot = curTop + rowH
            val rect = RectF(4f, curTop + 1.2f, w - 4f, bot - 1.2f)
            drawRowSurface(canvas, rect, r, idx, pal)

            if (!r.isToday && idx < rows.size - 1) {
                canvas.drawLine(8f, bot, w - 8f, bot, hairline)
            }

            val baseScale = (unitH / 32f).coerceIn(0.88f, 1.32f)
            val rowTextFactor = if (r.isToday) 1.22f else 1.0f
            val daySize = (17.0f * baseScale * rowTextFactor).coerceIn(15.5f, 24.5f)
            val dateSize = (15.8f * baseScale * rowTextFactor).coerceIn(14.5f, 23.0f)
            val timeSize = (17.2f * baseScale * rowTextFactor).coerceIn(15.8f, 24.5f)

            dayP.textSize = daySize
            dateP.textSize = dateSize
            timeP.textSize = timeSize

            val yBase = curTop + rowH * 0.66f
            dayP.color = when {
                r.isToday -> pal.todayHighlight
                r.isKadir -> pal.kadirAccent
                r.isEyyam -> pal.eyyamAccent
                else -> pal.primary
            }
            val dayStr = if (r.isKadir) "★${r.day}" else if (r.isEyyam) "☾${r.day}" else "${r.day}"
            canvas.drawText(dayStr, xs[0], yBase, dayP)

            dateP.typeface = if (r.isToday || r.isFriday) boldType else baseType
            dateP.color = when {
                r.isToday -> pal.todayPrimary
                r.isFriday -> pal.imsak
                else -> pal.muted
            }
            val dateText = if (r.weekday.isNotEmpty()) "${r.shortDate} ${r.weekday}" else r.shortDate
            canvas.drawText(dateText, xs[1], yBase, dateP)

            timeP.typeface = boldType
            timeP.color = if (r.isToday) pal.todayHighlight else pal.imsak
            canvas.drawText(r.imsak, xs[2], yBase, timeP)

            timeP.typeface = if (r.isToday) boldType else baseType
            timeP.color = if (r.isToday) pal.todaySecondary else pal.muted
            canvas.drawText(r.gunes, xs[3], yBase, timeP)
            canvas.drawText(r.ogle, xs[4], yBase, timeP)
            canvas.drawText(r.ikindi, xs[5], yBase, timeP)

            timeP.typeface = boldType
            timeP.color = if (r.isToday) pal.todayHighlight else pal.aksam
            canvas.drawText(r.aksam, xs[6], yBase, timeP)

            timeP.color = if (r.isToday) pal.todayPrimary else pal.primary
            canvas.drawText(r.yatsi, xs[7], yBase, timeP)

            curTop = bot
        }
    }

    private fun drawRowSurface(
        canvas: Canvas,
        rect: RectF,
        r: FullMonthImsakiyeDay,
        idx: Int,
        pal: ImsakiyePalette
    ) {
        val fillPaint = Paint(Paint.ANTI_ALIAS_FLAG)
        when {
            r.isToday -> {
                fillPaint.color = pal.todayFill
                canvas.drawRoundRect(rect, 13f, 13f, fillPaint)
                if (pal.todayHasStroke) {
                    val strokePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                        style = Paint.Style.STROKE
                        strokeWidth = 2.2f
                        color = pal.todayStroke
                    }
                    canvas.drawRoundRect(rect, 13f, 13f, strokePaint)
                }
            }
            r.isKadir -> {
                fillPaint.color = pal.kadirFill
                canvas.drawRoundRect(rect, 8f, 8f, fillPaint)
            }
            r.isFriday -> {
                fillPaint.color = pal.fridayFill
                canvas.drawRoundRect(rect, 8f, 8f, fillPaint)
            }
            idx % 2 == 1 -> {
                fillPaint.color = pal.rowOdd
                canvas.drawRoundRect(rect, 6f, 6f, fillPaint)
            }
            else -> {
                fillPaint.color = pal.rowEven
                canvas.drawRoundRect(rect, 6f, 6f, fillPaint)
            }
        }
    }

    private fun drawMinimalFooter(
        canvas: Canvas,
        w: Int,
        h: Int,
        data: FullMonthImsakiyeData,
        pal: ImsakiyePalette
    ) {
        val caption = if (data.isRamadan) {
            val kPart = if (data.kadirDateStr.isNotEmpty()) "★ Kadir: ${data.kadirDateStr} · " else ""
            "$kPart${data.monthName} ${data.hijriYear} (${data.totalDays} Gün)"
        } else {
            "${data.monthName} ${data.hijriYear} · ☾ 13-15 Eyyâm-ı Bîd"
        }
        val fp = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = pal.muted
            textSize = 14.2f
            isFakeBoldText = true
            typeface = Typeface.create("sans-serif-medium", Typeface.BOLD)
            textAlign = Paint.Align.CENTER
        }
        canvas.drawText(caption, w / 2f, h - 9f, fp)
    }
}
