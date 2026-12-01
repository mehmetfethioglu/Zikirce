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

object TraditionalImsakiyeCanvasRenderer {
    private const val TAG = "ModernImsakiyeCanvas"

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
        val cur = if (ramadanActive) ramadanCur.coerceIn(1, tot) else (hijri.first.toIntOrNull()?.coerceIn(1, tot) ?: 1)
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
        targetWidth: Int = 496,
        targetHeight: Int = 900
    ): Bitmap? {
        return try {
            val w = targetWidth.coerceIn(440, 560)
            val h = targetHeight.coerceIn(600, 980)
            val bitmap = Bitmap.createBitmap(w, h, Bitmap.Config.RGB_565)
            val canvas = Canvas(bitmap)
            drawCleanSurface(canvas, w, h, isDark)
            drawModernColumnHeaders(canvas, w, data.isRamadan, isDark)
            drawEditorialRows(canvas, w, h, data, isDark)
            drawMinimalFooter(canvas, w, h, data, isDark)
            bitmap
        } catch (e: Exception) {
            Log.w(TAG, "drawTraditionalImsakiyeBitmap error", e)
            null
        }
    }

    private fun drawCleanSurface(canvas: Canvas, w: Int, h: Int, isDark: Boolean) {
        val bgPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            shader = if (isDark) {
                LinearGradient(0f, 0f, 0f, h.toFloat(), Color.parseColor("#0B0F14"), Color.parseColor("#111827"), Shader.TileMode.CLAMP)
            } else {
                LinearGradient(0f, 0f, 0f, h.toFloat(), Color.parseColor("#FFFFFF"), Color.parseColor("#F6F8FA"), Shader.TileMode.CLAMP)
            }
        }
        canvas.drawRect(0f, 0f, w.toFloat(), h.toFloat(), bgPaint)
    }

    private fun drawModernColumnHeaders(canvas: Canvas, w: Int, isRamadan: Boolean, isDark: Boolean) {
        val xs = computeColCenters(w)
        val headerP = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = if (isDark) Color.parseColor("#94A3B8") else Color.parseColor("#64748B")
            textSize = 10.8f
            isFakeBoldText = true
            typeface = Typeface.create("sans-serif-medium", Typeface.BOLD)
            textAlign = Paint.Align.CENTER
        }
        val labels = listOf("GÜN", "TARİH", "İMSAK", "GÜNEŞ", "ÖĞLE", "İKİNDİ", if (isRamadan) "İFTAR" else "AKŞAM", "YATSI")
        labels.forEachIndexed { idx, s ->
            headerP.textAlign = if (idx == 1) Paint.Align.LEFT else Paint.Align.CENTER
            canvas.drawText(s, xs[idx], 18f, headerP)
        }
        val rule = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            strokeWidth = 1.0f
            color = if (isDark) Color.parseColor("#1E293B") else Color.parseColor("#E2E8F0")
        }
        canvas.drawLine(6f, 25f, w - 6f, 25f, rule)
    }

    private fun computeColCenters(w: Int): FloatArray {
        val fw = w.toFloat()
        return floatArrayOf(
            fw * 0.048f,
            fw * 0.088f,
            fw * 0.305f,
            fw * 0.432f,
            fw * 0.558f,
            fw * 0.684f,
            fw * 0.812f,
            fw * 0.936f
        )
    }

    private fun drawEditorialRows(canvas: Canvas, w: Int, h: Int, data: FullMonthImsakiyeData, isDark: Boolean) {
        val rows = data.days.take(30)
        if (rows.isEmpty()) return

        val topY = 29f
        val botY = (h - 26f).coerceAtLeast(topY + 290f)
        val rowH = (botY - topY) / rows.size.coerceAtLeast(29)
        val xs = computeColCenters(w)

        val emerald = if (isDark) Color.parseColor("#34D399") else Color.parseColor("#059669")
        val indigo = if (isDark) Color.parseColor("#818CF8") else Color.parseColor("#4F46E5")
        val rose = if (isDark) Color.parseColor("#FB7185") else Color.parseColor("#E11D48")
        val primary = if (isDark) Color.parseColor("#F8FAFC") else Color.parseColor("#0F172A")
        val muted = if (isDark) Color.parseColor("#94A3B8") else Color.parseColor("#64748B")
        val hairline = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            strokeWidth = 0.6f
            color = if (isDark) Color.parseColor("#17202C") else Color.parseColor("#E9EEF5")
        }

        val fontScale = (rowH / 26f).coerceIn(0.86f, 1.15f)
        val dayP = Paint(Paint.ANTI_ALIAS_FLAG).apply { textSize = 12f * fontScale; isFakeBoldText = true; textAlign = Paint.Align.CENTER }
        val dateP = Paint(Paint.ANTI_ALIAS_FLAG).apply { textSize = 11.4f * fontScale; textAlign = Paint.Align.LEFT }
        val timeP = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            textSize = 12.2f * fontScale
            isFakeBoldText = true
            typeface = Typeface.MONOSPACE
            textAlign = Paint.Align.CENTER
        }

        rows.forEachIndexed { idx, r ->
            val top = topY + idx * rowH
            val bot = top + rowH
            drawModernRowSurface(canvas, RectF(4f, top + 0.8f, w - 4f, bot - 0.8f), r, idx, isDark)
            if (!r.isToday && idx < rows.size - 1) {
                canvas.drawLine(8f, bot, w - 8f, bot, hairline)
            }

            val yBase = top + rowH * 0.68f
            dayP.color = when {
                r.isToday -> Color.WHITE
                r.isKadir -> rose
                r.isEyyam -> indigo
                else -> primary
            }
            val dayStr = if (r.isKadir) "★${r.day}" else if (r.isEyyam) "☾${r.day}" else "${r.day}"
            canvas.drawText(dayStr, xs[0], yBase, dayP)

            dateP.color = when {
                r.isToday -> Color.WHITE
                r.isFriday -> emerald
                else -> muted
            }
            dateP.isFakeBoldText = r.isToday || r.isFriday
            canvas.drawText("${r.shortDate} ${r.weekday}", xs[1], yBase, dateP)

            timeP.color = if (r.isToday) Color.WHITE else emerald
            canvas.drawText(r.imsak, xs[2], yBase, timeP)

            timeP.isFakeBoldText = r.isToday
            timeP.color = if (r.isToday) Color.parseColor("#E2F8F0") else muted
            canvas.drawText(r.gunes, xs[3], yBase, timeP)
            canvas.drawText(r.ogle, xs[4], yBase, timeP)
            canvas.drawText(r.ikindi, xs[5], yBase, timeP)

            timeP.isFakeBoldText = true
            timeP.color = if (r.isToday) Color.WHITE else indigo
            canvas.drawText(r.aksam, xs[6], yBase, timeP)

            timeP.color = if (r.isToday) Color.parseColor("#ECFDF5") else primary
            canvas.drawText(r.yatsi, xs[7], yBase, timeP)
        }
    }

    private fun drawModernRowSurface(canvas: Canvas, rect: RectF, r: FullMonthImsakiyeDay, idx: Int, isDark: Boolean) {
        val paint = Paint(Paint.ANTI_ALIAS_FLAG)
        when {
            r.isToday -> {
                paint.color = if (isDark) Color.parseColor("#059669") else Color.parseColor("#059669")
                canvas.drawRoundRect(rect, 9f, 9f, paint)
            }
            r.isKadir -> {
                paint.color = if (isDark) Color.parseColor("#2A141D") else Color.parseColor("#FFF1F2")
                canvas.drawRoundRect(rect, 6f, 6f, paint)
            }
            r.isFriday -> {
                paint.color = if (isDark) Color.parseColor("#0D231C") else Color.parseColor("#ECFDF5")
                canvas.drawRoundRect(rect, 6f, 6f, paint)
            }
            idx % 2 == 1 -> {
                paint.color = if (isDark) Color.parseColor("#131B26") else Color.parseColor("#F2F5F9")
                canvas.drawRoundRect(rect, 5f, 5f, paint)
            }
        }
    }

    private fun drawMinimalFooter(canvas: Canvas, w: Int, h: Int, data: FullMonthImsakiyeData, isDark: Boolean) {
        val caption = if (data.isRamadan) {
            val kPart = if (data.kadirDateStr.isNotEmpty()) "★ Kadir Gecesi: ${data.kadirDateStr}  ·  " else ""
            "${kPart}${data.monthName} ${data.hijriYear} (${data.totalDays} Gün)"
        } else {
            "${data.monthName} ${data.hijriYear} (${data.startDate} – ${data.endDate})  ·  ☾ 13-15 Eyyâm-ı Bîd"
        }
        val fp = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = if (isDark) Color.parseColor("#94A3B8") else Color.parseColor("#64748B")
            textSize = 11.2f
            isFakeBoldText = true
            typeface = Typeface.create("sans-serif-medium", Typeface.BOLD)
            textAlign = Paint.Align.CENTER
        }
        canvas.drawText(caption, w / 2f, h - 8f, fp)
    }
}
