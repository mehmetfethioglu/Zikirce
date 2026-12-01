package com.akarworks.zikirce.widgets

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.Bundle
import android.os.SystemClock
import android.util.Log
import android.widget.RemoteViews
import com.akarworks.zikirce.R
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import java.util.Calendar
import java.util.Locale

class RamadanCountdownWidgetProvider : AppWidgetProvider() {

    override fun onReceive(context: Context?, intent: Intent?) {
        super.onReceive(context, intent)
        if (context == null || intent == null) return

        if (intent.action == AppWidgetManager.ACTION_APPWIDGET_UPDATE ||
            intent.action == Intent.ACTION_USER_PRESENT ||
            intent.action == Intent.ACTION_BOOT_COMPLETED ||
            intent.action == Intent.ACTION_CONFIGURATION_CHANGED ||
            intent.action == Intent.ACTION_DATE_CHANGED ||
            intent.action == Intent.ACTION_TIME_CHANGED ||
            intent.action == Intent.ACTION_TIMEZONE_CHANGED
        ) {
            val manager = AppWidgetManager.getInstance(context) ?: return
            val component = ComponentName(context, RamadanCountdownWidgetProvider::class.java)
            val ids = manager.getAppWidgetIds(component)
            if (ids != null && ids.isNotEmpty()) {
                for (id in ids) {
                    updateWidget(context, manager, id)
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

    override fun onAppWidgetOptionsChanged(
        context: Context?,
        appWidgetManager: AppWidgetManager?,
        appWidgetId: Int,
        newOptions: Bundle?
    ) {
        super.onAppWidgetOptionsChanged(context, appWidgetManager, appWidgetId, newOptions)
        if (context != null && appWidgetManager != null) {
            updateWidget(context, appWidgetManager, appWidgetId)
        }
    }

    companion object {
        private const val TAG = "RamadanCountdownWidget"

        fun updateWidget(context: Context, appWidgetManager: AppWidgetManager, appWidgetId: Int) {
            CoroutineScope(Dispatchers.IO).launch {
                try {
                    val views = RemoteViews(context.packageName, R.layout.widget_ramadan_countdown)

                    val city = WidgetDataHelper.getStringPref(context, "SelectedCity", "İstanbul")
                    val cachedTimes = WidgetDataHelper.getCachedPrayerTimes(context, city)
                    val ramadanActive = WidgetDataHelper.getBooleanPref(context, "RamadanActive", false)
                    val ramadanCur = WidgetDataHelper.getIntPref(context, "RamadanCurrentDay", 1).coerceIn(1, 30)
                    val ramadanTot = WidgetDataHelper.getIntPref(context, "RamadanTotalDays", 30).coerceIn(29, 30)
                    val fullJson = WidgetDataHelper.getStringPref(context, "FullMonthImsakiyeJson", "")

                    val fullData = TraditionalImsakiyeCanvasRenderer.parseFullMonthImsakiye(
                        jsonStr = fullJson,
                        cached = cachedTimes,
                        ramadanActive = ramadanActive,
                        ramadanCur = ramadanCur,
                        ramadanTot = ramadanTot
                    )

                    val imsakStr = WidgetDataHelper.getStringPref(context, "RamadanImsak", cachedTimes.imsak).ifEmpty { cachedTimes.imsak }
                    val iftarStr = WidgetDataHelper.getStringPref(context, "RamadanIftar", cachedTimes.aksam).ifEmpty { cachedTimes.aksam }
                    val targetInfo = computeCountdownTarget(fullData.isRamadan, cachedTimes, imsakStr, iftarStr)

                    views.setTextViewText(R.id.widget_ram_title, fullData.title)
                    views.setTextViewText(R.id.widget_ram_subtitle, "$city • ${fullData.hijriYear} Hicri")
                    views.setTextViewText(R.id.widget_ram_pill_imsak, imsakStr)
                    views.setTextViewText(R.id.widget_ram_pill_evening_label, if (fullData.isRamadan) "İFTAR" else "AKŞAM")
                    views.setTextViewText(R.id.widget_ram_pill_evening, iftarStr)
                    views.setTextViewText(R.id.widget_ram_pill_day, "${fullData.currentDay} / ${fullData.totalDays}")
                    views.setTextViewText(R.id.widget_ram_target_label, targetInfo.first)

                    val targetRealtime = SystemClock.elapsedRealtime() + targetInfo.second
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                        views.setChronometerCountDown(R.id.widget_ram_chronometer, true)
                    }
                    views.setChronometer(R.id.widget_ram_chronometer, targetRealtime, null, true)

                    val bodyHeightPx = resolveTargetBodyHeight(appWidgetManager, appWidgetId)
                    val lightBmp = TraditionalImsakiyeCanvasRenderer.drawTraditionalImsakiyeBitmap(
                        fullData,
                        isDark = false,
                        targetWidth = 496,
                        targetHeight = bodyHeightPx
                    )
                    val darkBmp = TraditionalImsakiyeCanvasRenderer.drawTraditionalImsakiyeBitmap(
                        fullData,
                        isDark = true,
                        targetWidth = 496,
                        targetHeight = bodyHeightPx
                    )
                    if (lightBmp != null && darkBmp != null) {
                        views.setImageViewBitmap(R.id.widget_image_light, lightBmp)
                        views.setImageViewBitmap(R.id.widget_image_dark, darkBmp)
                    }

                    bindClickTargets(context, views, fullData.isRamadan)
                    appWidgetManager.updateAppWidget(appWidgetId, views)
                } catch (e: Exception) {
                    Log.w(TAG, "updateWidget error", e)
                }
            }
        }

        private fun resolveTargetBodyHeight(manager: AppWidgetManager, widgetId: Int): Int {
            val opts = manager.getAppWidgetOptions(widgetId)
            val minW = opts?.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 320)?.toFloat() ?: 320f
            val maxH = opts?.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT, 640)?.toFloat() ?: 640f
            val ratio = if (minW > 120f && maxH > 200f) {
                ((maxH - 135f).coerceAtLeast(240f) / minW).coerceIn(1.25f, 1.96f)
            } else {
                1.82f
            }
            return (496f * ratio).toInt().coerceIn(620, 960)
        }

        private fun bindClickTargets(context: Context, views: RemoteViews, isRamadan: Boolean) {
            val defaultTab = if (isRamadan) 2 else 0
            views.setOnClickPendingIntent(
                R.id.widget_root_layout,
                WidgetDataHelper.createWidgetLaunchPendingIntent(
                    context = context,
                    requestCode = 122,
                    deepLinkUri = "zikirce://namaz?tab=$defaultTab",
                    route = "/namaz?tab=$defaultTab"
                )
            )
            views.setOnClickPendingIntent(
                R.id.widget_ims_btn_vakitler,
                WidgetDataHelper.createWidgetLaunchPendingIntent(
                    context = context,
                    requestCode = 131,
                    deepLinkUri = "zikirce://namaz?tab=0",
                    route = "/namaz?tab=0"
                )
            )
            views.setOnClickPendingIntent(
                R.id.widget_ims_btn_ucaylar,
                WidgetDataHelper.createWidgetLaunchPendingIntent(
                    context = context,
                    requestCode = 132,
                    deepLinkUri = "zikirce://namaz?tab=1",
                    route = "/namaz?tab=1"
                )
            )
            views.setOnClickPendingIntent(
                R.id.widget_ims_btn_imsakiye,
                WidgetDataHelper.createWidgetLaunchPendingIntent(
                    context = context,
                    requestCode = 133,
                    deepLinkUri = "zikirce://namaz?tab=2",
                    route = "/namaz?tab=2"
                )
            )
        }

        private fun computeCountdownTarget(
            ramadanActive: Boolean,
            cached: WidgetPrayerTimes,
            imsakStr: String,
            iftarStr: String
        ): Pair<String, Long> {
            if (!ramadanActive) {
                val next = WidgetDataHelper.calculateNextPrayer(cached)
                return Pair("${next.name.uppercase(Locale.forLanguageTag("tr-TR"))} VAKTİ", next.remainingMs.coerceAtLeast(0L))
            }
            val now = Calendar.getInstance()
            val nowSec = now.get(Calendar.HOUR_OF_DAY) * 3600 + now.get(Calendar.MINUTE) * 60 + now.get(Calendar.SECOND)
            val imsakSec = WidgetDataHelper.parseTimeMinutes(imsakStr) * 60
            val iftarSec = WidgetDataHelper.parseTimeMinutes(iftarStr) * 60
            return if (nowSec in imsakSec until iftarSec) {
                Pair("İFTARA KALAN", ((iftarSec - nowSec).coerceAtLeast(0)) * 1000L)
            } else {
                val remSec = if (nowSec < imsakSec) (imsakSec - nowSec) else (86400 - nowSec + imsakSec)
                Pair("SAHURA KALAN", remSec.coerceAtLeast(0) * 1000L)
            }
        }
    }
}
