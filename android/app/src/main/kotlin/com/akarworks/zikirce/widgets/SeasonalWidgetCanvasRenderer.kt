package com.akarworks.zikirce.widgets

import android.content.Context
import android.graphics.*
import android.text.TextPaint
import android.util.Log

object SeasonalWidgetCanvasRenderer {
    private const val TAG = "SeasonalWidgetRenderer"
    private const val WIDTH = 820
    private const val HEIGHT = 275

    fun parseThreeDayRows(jsonStr: String, cached: WidgetPrayerTimes) =
        SeasonalWidgetDataParser.parseThreeDayRows(jsonStr, cached)

    fun parseHijriSchedule(
        jsonStr: String,
        cached: WidgetPrayerTimes,
        fallbackRows: List<ImsakiyeRowItem>
    ) = SeasonalWidgetDataParser.parseHijriSchedule(jsonStr, cached, fallbackRows)

    fun parseUpcomingReligiousDays(context: Context, jsonStr: String) =
        SeasonalWidgetDataParser.parseUpcomingReligiousDays(context, jsonStr)

    fun drawImsakiyeOrHijriMonthBitmap(
        data: SeasonalImsakiyeWidgetData,
        isDark: Boolean
    ): Bitmap? {
        return try {
            val bitmap = Bitmap.createBitmap(WIDTH, HEIGHT, Bitmap.Config.ARGB_8888)
            val canvas = Canvas(bitmap)
            if (data.ramadanActive) {
                drawRamadanThreeDayTable(canvas, data, isDark)
            } else {
                drawHijriMonthTimetable(canvas, data.hijriSchedule, isDark)
            }
            bitmap
        } catch (e: Exception) {
            Log.w(TAG, "drawImsakiyeOrHijriMonthBitmap error", e)
            null
        }
    }

    private fun drawRamadanThreeDayTable(
        canvas: Canvas,
        data: SeasonalImsakiyeWidgetData,
        isDark: Boolean
    ) {
        val gold = if (isDark) Color.parseColor("#E6C76E") else Color.parseColor("#9A6B16")
        val emerald = if (isDark) Color.parseColor("#34D399") else Color.parseColor("#047857")
        val muted = if (isDark) Color.parseColor("#9DB0A8") else Color.parseColor("#5D6E68")
        val primary = if (isDark) Color.parseColor("#F5F2EB") else Color.parseColor("#1E2B27")

        val colsX = floatArrayOf(18f, 185f, 330f, 455f, 580f, 705f)
        val headers = listOf("GÜN", "TARİH", "İMSAK", "GÜNEŞ", "İFTAR", "YATSI")
        val headerPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = muted
            textSize = 18f
            isFakeBoldText = true
        }
        headers.forEachIndexed { idx, h -> canvas.drawText(h, colsX[idx], 22f, headerPaint) }

        data.threeDayRows.take(3).forEachIndexed { idx, r ->
            val top = 34f + idx * 66f
            val rect = RectF(4f, top, WIDTH - 4f, top + 56f)
            drawTableRowBox(canvas, rect, r.isToday, isDark, emerald, gold)

            val labelP = TextPaint(Paint.ANTI_ALIAS_FLAG).apply {
                color = if (r.isToday) emerald else primary
                textSize = 21.5f
                isFakeBoldText = true
            }
            val title = "${if (r.isKadir) "★ " else ""}${r.dayTag} (${r.label})"
            canvas.drawText(SeasonalWidgetDataParser.ellipsize(title, labelP, 160f), colsX[0], top + 36f, labelP)

            val dateP = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = muted; textSize = 19.5f; isFakeBoldText = r.isToday }
            canvas.drawText(r.shortDate, colsX[1], top + 36f, dateP)

            val tp = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                textSize = 22.5f
                isFakeBoldText = true
                typeface = Typeface.MONOSPACE
            }
            tp.color = emerald; canvas.drawText(r.imsak, colsX[2], top + 36f, tp)
            tp.color = muted; canvas.drawText(r.gunes, colsX[3], top + 36f, tp)
            tp.color = gold; canvas.drawText(r.aksam, colsX[4], top + 36f, tp)
            tp.color = primary; canvas.drawText(r.yatsi, colsX[5], top + 36f, tp)
        }

        val ratio = (data.ramadanCurrentDay.toFloat() / data.ramadanTotalDays.coerceAtLeast(29)).coerceIn(0f, 1f)
        drawProgressStrip(canvas, 250f, ratio, "${data.ramadanCurrentDay}/${data.ramadanTotalDays}. Gün", isDark, emerald, gold)
    }

    private fun drawHijriMonthTimetable(canvas: Canvas, sched: HijriMonthScheduleData, isDark: Boolean) {
        val gold = if (isDark) Color.parseColor("#E6C76E") else Color.parseColor("#9A6B16")
        val emerald = if (isDark) Color.parseColor("#34D399") else Color.parseColor("#047857")
        val muted = if (isDark) Color.parseColor("#9DB0A8") else Color.parseColor("#5D6E68")
        val primary = if (isDark) Color.parseColor("#F5F2EB") else Color.parseColor("#1E2B27")

        val ratio = (sched.currentDay.toFloat() / sched.totalDays.coerceAtLeast(29)).coerceIn(0f, 1f)
        drawLunarPipsHeader(canvas, sched, ratio, isDark, gold, primary)

        val colsX = floatArrayOf(18f, 195f, 325f, 450f, 575f, 700f)
        val headers = listOf("HİCRİ GÜN", "İMSAK", "ÖĞLE", "İKİNDİ", "AKŞAM", "YATSI")
        val hPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = muted; textSize = 16.5f; isFakeBoldText = true }
        headers.forEachIndexed { idx, h -> canvas.drawText(h, colsX[idx], 54f, hPaint) }

        sched.rollingDays.take(3).forEachIndexed { idx, r ->
            val top = 64f + idx * 49f
            val rect = RectF(4f, top, WIDTH - 4f, top + 43f)
            drawTableRowBox(canvas, rect, r.isToday, isDark, emerald, gold)

            val labelP = TextPaint(Paint.ANTI_ALIAS_FLAG).apply {
                color = if (r.isToday) emerald else primary
                textSize = 19.5f
                isFakeBoldText = true
            }
            canvas.drawText(
                SeasonalWidgetDataParser.ellipsize("${r.dayTag} · ${r.shortDate}", labelP, 168f),
                colsX[0],
                top + 28f,
                labelP
            )
            val tp = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                textSize = 20.5f
                isFakeBoldText = true
                typeface = Typeface.MONOSPACE
            }
            tp.color = emerald; canvas.drawText(r.imsak, colsX[1], top + 28f, tp)
            tp.color = muted; canvas.drawText(r.ogle, colsX[2], top + 28f, tp)
            tp.color = muted; canvas.drawText(r.ikindi, colsX[3], top + 28f, tp)
            tp.color = gold; canvas.drawText(r.aksam, colsX[4], top + 28f, tp)
            tp.color = primary; canvas.drawText(r.yatsi, colsX[5], top + 28f, tp)
        }

        drawHijriMonthlyAnchorStrip(canvas, sched.anchors.take(3), 218f, isDark, gold, primary)
    }

    private fun drawLunarPipsHeader(
        canvas: Canvas,
        sched: HijriMonthScheduleData,
        ratio: Float,
        isDark: Boolean,
        gold: Int,
        primary: Int
    ) {
        val titleP = TextPaint(Paint.ANTI_ALIAS_FLAG).apply { color = primary; textSize = 19f; isFakeBoldText = true }
        canvas.drawText("${sched.monthName} ${sched.year} · ${sched.currentDay}/${sched.totalDays}. Gün", 8f, 24f, titleP)

        val trackLeft = 360f
        val trackRight = WIDTH - 10f
        val step = (trackRight - trackLeft) / (sched.totalDays - 1).coerceAtLeast(1)
        val dotP = Paint(Paint.ANTI_ALIAS_FLAG)
        for (d in 1..sched.totalDays) {
            val cx = trackLeft + (d - 1) * step
            when {
                d < sched.currentDay -> { dotP.color = gold; canvas.drawCircle(cx, 18f, 4.2f, dotP) }
                d == sched.currentDay -> { dotP.color = gold; canvas.drawCircle(cx, 18f, 7f, dotP) }
                else -> {
                    dotP.color = if (isDark) Color.parseColor("#33443C") else Color.parseColor("#D8D0C4")
                    canvas.drawCircle(cx, 18f, 3.6f, dotP)
                }
            }
        }
        drawProgressStrip(canvas, 32f, ratio, null, isDark, gold, gold)
    }

    private fun drawHijriMonthlyAnchorStrip(
        canvas: Canvas,
        anchors: List<HijriAnchorItem>,
        top: Float,
        isDark: Boolean,
        gold: Int,
        primary: Int
    ) {
        if (anchors.isEmpty()) return
        val cardW = (WIDTH - 24f) / anchors.size
        val bgP = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = if (isDark) Color.parseColor("#16231D") else Color.parseColor("#F1EADF")
        }
        val borderP = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            style = Paint.Style.STROKE
            strokeWidth = 1.4f
            color = if (isDark) Color.parseColor("#33D4AF37") else Color.parseColor("#33B8860B")
        }
        val tagP = TextPaint(Paint.ANTI_ALIAS_FLAG).apply { color = gold; textSize = 16f; isFakeBoldText = true }
        val timeP = TextPaint(Paint.ANTI_ALIAS_FLAG).apply { color = primary; textSize = 17f; isFakeBoldText = true }
        anchors.forEachIndexed { i, a ->
            val l = 4f + i * (cardW + 8f)
            val rect = RectF(l, top, l + cardW, HEIGHT - 4f)
            canvas.drawRoundRect(rect, 12f, 12f, bgP)
            canvas.drawRoundRect(rect, 12f, 12f, borderP)
            canvas.drawText(SeasonalWidgetDataParser.ellipsize("${a.tag} • ${a.gd}", tagP, cardW - 18f), l + 10f, top + 21f, tagP)
            canvas.drawText("İmsak ${a.imsak} · Akşam ${a.aksam}", l + 10f, top + 43f, timeP)
        }
    }

    fun drawReligiousDaysBitmap(data: SeasonalReligiousDaysWidgetData, isDark: Boolean): Bitmap? {
        return try {
            val bitmap = Bitmap.createBitmap(WIDTH, HEIGHT, Bitmap.Config.ARGB_8888)
            val canvas = Canvas(bitmap)
            drawThreeMonthsStepper(canvas, data, isDark)
            drawUpcomingDaysAgenda(canvas, data.upcomingDays.take(3), isDark)
            bitmap
        } catch (e: Exception) {
            Log.w(TAG, "drawReligiousDaysBitmap error", e)
            null
        }
    }

    private fun drawThreeMonthsStepper(canvas: Canvas, data: SeasonalReligiousDaysWidgetData, isDark: Boolean) {
        val gold = if (isDark) Color.parseColor("#E6C76E") else Color.parseColor("#9A6B16")
        val emerald = if (isDark) Color.parseColor("#34D399") else Color.parseColor("#047857")
        val inactive = if (isDark) Color.parseColor("#2A3B33") else Color.parseColor("#DFD6C7")
        val primary = if (isDark) Color.parseColor("#F5F2EB") else Color.parseColor("#1E2B27")

        val boxPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = if (isDark) Color.parseColor("#15231C") else Color.parseColor("#F3EDE0")
        }
        canvas.drawRoundRect(RectF(4f, 4f, WIDTH - 4f, 68f), 14f, 14f, boxPaint)

        val stages = listOf("Recep", "Şaban", "Ramazan")
        val startX = 22f
        val endX = if (data.voluntaryFastCount > 0) 535f else 630f
        val lineY = 26f
        val trackP = Paint(Paint.ANTI_ALIAS_FLAG).apply { strokeWidth = 5f; strokeCap = Paint.Cap.ROUND; color = inactive }
        canvas.drawLine(startX, lineY, endX, lineY, trackP)
        if (data.stageIndex > 0) {
            val ratio = ((data.stageIndex - 1) / 2f).coerceIn(0.08f, 1f)
            trackP.color = gold
            canvas.drawLine(startX, lineY, startX + (endX - startX) * ratio, lineY, trackP)
        }
        val dotP = Paint(Paint.ANTI_ALIAS_FLAG)
        val txtP = Paint(Paint.ANTI_ALIAS_FLAG).apply { textSize = 17.5f; isFakeBoldText = true }
        for (i in stages.indices) {
            val x = startX + ((endX - startX) * i / 2f)
            val reached = data.stageIndex >= (i + 1)
            dotP.color = if (reached) gold else inactive
            canvas.drawCircle(x, lineY, if (data.stageIndex == i + 1) 9f else 6.5f, dotP)
            txtP.color = if (reached) primary else if (isDark) Color.parseColor("#7D8E86") else Color.parseColor("#7D8882")
            txtP.textAlign = when (i) { 0 -> Paint.Align.LEFT; 1 -> Paint.Align.CENTER; else -> Paint.Align.RIGHT }
            canvas.drawText(stages[i], x, 54f, txtP)
        }

        val statusP = TextPaint(Paint.ANTI_ALIAS_FLAG).apply {
            color = if (data.threeMonthsActive) emerald else gold
            textSize = 18.5f
            isFakeBoldText = true
            textAlign = Paint.Align.RIGHT
        }
        val rightTxt = if (data.voluntaryFastCount > 0) "${data.threeMonthsLabel} · 🌙${data.voluntaryFastCount}" else data.threeMonthsLabel
        canvas.drawText(SeasonalWidgetDataParser.ellipsize(rightTxt, statusP, WIDTH - endX - 24f), WIDTH - 16f, 42f, statusP)
    }

    private fun drawUpcomingDaysAgenda(canvas: Canvas, days: List<UpcomingReligiousDayItem>, isDark: Boolean) {
        val gold = if (isDark) Color.parseColor("#E6C76E") else Color.parseColor("#9A6B16")
        val emerald = if (isDark) Color.parseColor("#34D399") else Color.parseColor("#047857")
        val primary = if (isDark) Color.parseColor("#F5F2EB") else Color.parseColor("#1E2B27")
        val muted = if (isDark) Color.parseColor("#9DB0A8") else Color.parseColor("#5D6E68")

        days.forEachIndexed { i, item ->
            val top = 78f + i * 65f
            val rect = RectF(4f, top, WIDTH - 4f, top + 56f)
            drawTableRowBox(canvas, rect, i == 0, isDark, gold, gold)

            val titleP = TextPaint(Paint.ANTI_ALIAS_FLAG).apply { color = primary; textSize = if (i == 0) 22f else 19.5f; isFakeBoldText = true }
            val subP = TextPaint(Paint.ANTI_ALIAS_FLAG).apply { color = muted; textSize = 16.5f }
            canvas.drawText(SeasonalWidgetDataParser.ellipsize("${item.emoji} ${item.title}", titleP, 580f), 18f, top + 25f, titleP)
            canvas.drawText(SeasonalWidgetDataParser.ellipsize("${item.shortDate}  •  ${item.hijriLabel}", subP, 580f), 20f, top + 47f, subP)

            val pillText = if (item.isTonight || item.daysLeft <= 0) "BU GECE" else "${item.daysLeft} GÜN"
            val pillColor = if (item.daysLeft <= 3) emerald else gold
            val pillRect = RectF(WIDTH - 134f, top + 11f, WIDTH - 14f, top + 45f)
            val pillBg = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                color = Color.argb(42, Color.red(pillColor), Color.green(pillColor), Color.blue(pillColor))
            }
            canvas.drawRoundRect(pillRect, 14f, 14f, pillBg)
            val pillP = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = pillColor; textSize = 17.5f; isFakeBoldText = true; textAlign = Paint.Align.CENTER }
            canvas.drawText(pillText, pillRect.centerX(), top + 34f, pillP)
        }
    }

    private fun drawTableRowBox(canvas: Canvas, rect: RectF, highlight: Boolean, isDark: Boolean, hiAccent: Int, borderAccent: Int) {
        val fill = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = when {
                highlight && isDark -> Color.parseColor("#183227")
                highlight -> Color.parseColor("#E9F6F0")
                isDark -> Color.parseColor("#131D18")
                else -> Color.parseColor("#FAF6EC")
            }
        }
        canvas.drawRoundRect(rect, 14f, 14f, fill)
        val stroke = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            style = Paint.Style.STROKE
            strokeWidth = if (highlight) 2.2f else 1.0f
            color = if (highlight) hiAccent else Color.argb(48, Color.red(borderAccent), Color.green(borderAccent), Color.blue(borderAccent))
        }
        canvas.drawRoundRect(rect, 14f, 14f, stroke)
    }

    private fun drawProgressStrip(canvas: Canvas, y: Float, ratio: Float, label: String?, isDark: Boolean, fillCol: Int, labelCol: Int) {
        val trackRight = if (label != null) WIDTH - 135f else WIDTH - 10f
        val barRect = RectF(8f, y, trackRight, y + 7f)
        val trackP = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = if (isDark) Color.parseColor("#24322B") else Color.parseColor("#E3DACB") }
        canvas.drawRoundRect(barRect, 4f, 4f, trackP)
        val fillW = (trackRight - 8f) * ratio.coerceIn(0.03f, 1f)
        canvas.drawRoundRect(RectF(8f, y, 8f + fillW, y + 7f), 4f, 4f, Paint(Paint.ANTI_ALIAS_FLAG).apply { color = fillCol })
        if (label != null) {
            val lp = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = labelCol; textSize = 17f; isFakeBoldText = true; textAlign = Paint.Align.RIGHT }
            canvas.drawText(label, WIDTH - 10f, y + 9f, lp)
        }
    }
}
