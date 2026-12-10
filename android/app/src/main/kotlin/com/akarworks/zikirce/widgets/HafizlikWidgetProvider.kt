package com.akarworks.zikirce.widgets

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.graphics.*
import android.text.TextPaint
import android.text.TextUtils
import android.widget.RemoteViews
import com.akarworks.zikirce.R
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch

data class HafizlikWidgetData(
    val rankTitle: String,
    val rankEmoji: String,
    val hamCount: Int,
    val pismisCount: Int,
    val hasCount: Int,
    val dueCount: Int,
    val healthPercent: Int,
    val streakDays: Int,
    val nextPageId: Int,
    val nextSurahName: String,
    val actionLabel: String
)

class HafizlikWidgetProvider : AppWidgetProvider() {

    override fun onReceive(context: Context?, intent: Intent?) {
        super.onReceive(context, intent)
        if (context == null || intent == null) return

        if (intent.action == AppWidgetManager.ACTION_APPWIDGET_UPDATE ||
            intent.action == Intent.ACTION_USER_PRESENT ||
            intent.action == Intent.ACTION_BOOT_COMPLETED
        ) {
            val appWidgetManager = AppWidgetManager.getInstance(context) ?: return
            val component = ComponentName(context, HafizlikWidgetProvider::class.java)
            val ids = appWidgetManager.getAppWidgetIds(component)
            if (ids != null && ids.isNotEmpty()) {
                for (id in ids) {
                    updateWidget(context, appWidgetManager, id)
                }
            }
        }
    }

    override fun onUpdate(
        context: Context?,
        appWidgetManager: AppWidgetManager?,
        appWidgetIds: IntArray?
    ) {
        if (context == null || appWidgetManager == null || appWidgetIds == null) return
        for (id in appWidgetIds) {
            updateWidget(context, appWidgetManager, id)
        }
    }

    companion object {
        private fun readInt(prefs: android.content.SharedPreferences, key: String, fallback: Int): Int {
            val raw = prefs.all[key]
            return (raw as? Number)?.toInt() ?: fallback
        }

        private fun fetchData(context: Context): HafizlikWidgetData {
            val prefs = context.getSharedPreferences("HomeWidgetPreferences", Context.MODE_PRIVATE)
            return HafizlikWidgetData(
                rankTitle = prefs.getString("HifzRankTitle", null) ?: "Mübtedi-i Hıfz",
                rankEmoji = prefs.getString("HifzRankEmoji", null) ?: "🌱",
                hamCount = readInt(prefs, "HifzHamCount", 0),
                pismisCount = readInt(prefs, "HifzPismisCount", 0),
                hasCount = readInt(prefs, "HifzHasCount", 0),
                dueCount = readInt(prefs, "HifzDueCount", 0),
                healthPercent = readInt(prefs, "HifzHealthPercent", 100),
                streakDays = readInt(prefs, "HifzStreakDays", 0),
                nextPageId = readInt(prefs, "HifzNextPageId", 582),
                nextSurahName = prefs.getString("HifzNextSurahName", null) ?: "Nebe",
                actionLabel = prefs.getString("HifzActionLabel", null) ?: "📖 Yeni Ders: Sayfa 582"
            )
        }

        fun updateWidget(context: Context, appWidgetManager: AppWidgetManager, appWidgetId: Int) {
            CoroutineScope(Dispatchers.IO).launch {
                try {
                    val views = RemoteViews(context.packageName, R.layout.widget_hafizlik)
                    val data = fetchData(context)

                    val lightBitmap = drawHafizlikBitmap(data, isDark = false)
                    val darkBitmap = drawHafizlikBitmap(data, isDark = true)

                    if (lightBitmap != null && darkBitmap != null) {
                        views.setImageViewBitmap(R.id.widget_image_light, lightBitmap)
                        views.setImageViewBitmap(R.id.widget_image_dark, darkBitmap)
                    }

                    val pendingIntent = WidgetDataHelper.createWidgetLaunchPendingIntent(
                        context = context,
                        requestCode = 117,
                        deepLinkUri = "zikirce://ezber",
                        route = "/ezber"
                    )
                    views.setOnClickPendingIntent(R.id.widget_root_layout, pendingIntent)
                    appWidgetManager.updateAppWidget(appWidgetId, views)
                } catch (_: Exception) {}
            }
        }

        private fun ellipsize(text: String, paint: TextPaint, maxWidth: Float): String {
            return TextUtils.ellipsize(text, paint, maxWidth, TextUtils.TruncateAt.END).toString()
        }

        private fun drawHafizlikBitmap(data: HafizlikWidgetData, isDark: Boolean): Bitmap? {
            return try {
                val width = 640
                val height = 300
                val bitmap = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
                val canvas = Canvas(bitmap)

                val cardRect = RectF(4f, 4f, width - 4f, height - 4f)
                val corner = 40f
                val hasDue = data.dueCount > 0

                val bgPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                    style = Paint.Style.FILL
                    color = if (isDark) Color.parseColor("#111A16") else Color.parseColor("#F8FCFA")
                }
                canvas.drawRoundRect(cardRect, corner, corner, bgPaint)

                val borderPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                    style = Paint.Style.STROKE
                    strokeWidth = 2.5f
                    color = if (hasDue) {
                        Color.parseColor("#F59E0B")
                    } else if (isDark) {
                        Color.parseColor("#2A443A")
                    } else {
                        Color.parseColor("#CFE3DB")
                    }
                }
                canvas.drawRoundRect(cardRect, corner, corner, borderPaint)

                val accent = if (isDark) Color.parseColor("#3EA388") else Color.parseColor("#236B56")
                val primaryText = if (isDark) Color.parseColor("#ECFAF4") else Color.parseColor("#1A2B25")
                val secondaryText = if (isDark) Color.parseColor("#9AB5AB") else Color.parseColor("#526E64")

                val titlePaint = TextPaint(Paint.ANTI_ALIAS_FLAG).apply {
                    color = accent
                    textSize = 21f
                    isFakeBoldText = true
                    typeface = Typeface.create("sans-serif-medium", Typeface.BOLD)
                }
                canvas.drawText("🕌 HAFIZLIK RAHLESİ", 28f, 46f, titlePaint)

                val rankPaint = TextPaint(Paint.ANTI_ALIAS_FLAG).apply {
                    color = primaryText
                    textSize = 28f
                    isFakeBoldText = true
                    typeface = Typeface.create("sans-serif", Typeface.BOLD)
                }
                canvas.drawText(ellipsize("${data.rankEmoji} ${data.rankTitle}", rankPaint, 380f), 28f, 84f, rankPaint)

                // Top right badge
                val badgeBg = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                    color = if (hasDue) Color.parseColor("#33F59E0B") else Color.parseColor("#2210B981")
                }
                val badgeRect = RectF(442f, 24f, 612f, 70f)
                canvas.drawRoundRect(badgeRect, 18f, 18f, badgeBg)

                val badgeTextPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                    color = if (hasDue) Color.parseColor("#D97706") else Color.parseColor("#10B981")
                    textSize = 20f
                    isFakeBoldText = true
                    textAlign = Paint.Align.CENTER
                }
                val badgeText = if (hasDue) "⚠️ ${data.dueCount} Tekrar" else "%${data.healthPercent} Sağlık"
                canvas.drawText(badgeText, badgeRect.centerX(), 54f, badgeTextPaint)

                // Stage Pills Row
                val pills = listOf(
                    Triple("Ham ${data.hamCount}", Color.parseColor("#EF4444"), if (isDark) Color.parseColor("#2D1919") else Color.parseColor("#FEE2E2")),
                    Triple("Pişmiş ${data.pismisCount}", Color.parseColor("#D97706"), if (isDark) Color.parseColor("#2E2616") else Color.parseColor("#FEF3C7")),
                    Triple("Has ${data.hasCount}", Color.parseColor("#10B981"), if (isDark) Color.parseColor("#162E24") else Color.parseColor("#D1FAE5")),
                    Triple("🔥 ${data.streakDays}g", Color.parseColor("#0284C7"), if (isDark) Color.parseColor("#162634") else Color.parseColor("#E0F2FE"))
                )
                val pillStartX = 28f
                val pillW = 138f
                val pillGap = 11f
                val pillPaint = Paint(Paint.ANTI_ALIAS_FLAG)
                val pillTxtPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                    textSize = 20f
                    isFakeBoldText = true
                    textAlign = Paint.Align.CENTER
                }

                pills.forEachIndexed { idx, p ->
                    val left = pillStartX + idx * (pillW + pillGap)
                    val rect = RectF(left, 114f, left + pillW, 174f)
                    pillPaint.color = p.third
                    canvas.drawRoundRect(rect, 18f, 18f, pillPaint)
                    pillTxtPaint.color = p.second
                    canvas.drawText(p.first, rect.centerX(), 151f, pillTxtPaint)
                }

                // Bottom Action Strip
                val footerRect = RectF(28f, 198f, 612f, 272f)
                val footerPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                    color = if (isDark) Color.parseColor("#1A2923") else Color.parseColor("#E8F3EE")
                }
                canvas.drawRoundRect(footerRect, 20f, 20f, footerPaint)

                val footerTitlePaint = TextPaint(Paint.ANTI_ALIAS_FLAG).apply {
                    color = if (hasDue) Color.parseColor("#F59E0B") else primaryText
                    textSize = 22f
                    isFakeBoldText = true
                }
                canvas.drawText(ellipsize(data.actionLabel, footerTitlePaint, 360f), 46f, 243f, footerTitlePaint)

                val subRightPaint = TextPaint(Paint.ANTI_ALIAS_FLAG).apply {
                    color = secondaryText
                    textSize = 19f
                    textAlign = Paint.Align.RIGHT
                }
                canvas.drawText(ellipsize("${data.nextSurahName} ›", subRightPaint, 180f), 594f, 242f, subRightPaint)

                bitmap
            } catch (_: Exception) {
                null
            }
        }
    }
}
