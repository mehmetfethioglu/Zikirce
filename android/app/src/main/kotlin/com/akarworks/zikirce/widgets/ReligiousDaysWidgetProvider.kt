package com.akarworks.zikirce.widgets

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.util.Log
import android.widget.RemoteViews
import com.akarworks.zikirce.R
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch

class ReligiousDaysWidgetProvider : AppWidgetProvider() {

    override fun onReceive(context: Context?, intent: Intent?) {
        super.onReceive(context, intent)
        if (context == null || intent == null) return

        if (intent.action == AppWidgetManager.ACTION_APPWIDGET_UPDATE ||
            intent.action == Intent.ACTION_USER_PRESENT ||
            intent.action == Intent.ACTION_BOOT_COMPLETED ||
            intent.action == Intent.ACTION_DATE_CHANGED ||
            intent.action == Intent.ACTION_TIME_CHANGED ||
            intent.action == Intent.ACTION_TIMEZONE_CHANGED
        ) {
            val manager = AppWidgetManager.getInstance(context) ?: return
            val component = ComponentName(context, ReligiousDaysWidgetProvider::class.java)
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

    companion object {
        private const val TAG = "ReligiousDaysWidget"

        fun updateWidget(context: Context, appWidgetManager: AppWidgetManager, appWidgetId: Int) {
            CoroutineScope(Dispatchers.IO).launch {
                try {
                    val views = RemoteViews(context.packageName, R.layout.widget_religious_days)

                    val hijriPair = WidgetDataHelper.calculateHijri()
                    val fallbackHijri = "${hijriPair.first} ${hijriPair.second} ${hijriPair.third}"
                    val hijriDisplay = WidgetDataHelper.getStringPref(context, "HijriDisplayDate", fallbackHijri)
                    val gregDisplay = WidgetDataHelper.getStringPref(context, "GregorianDisplayDate", "")
                    val daysLeft = WidgetDataHelper.getIntPref(context, "NextSpecialDayDaysLeft", 0)

                    val threeMonthsActive = WidgetDataHelper.getBooleanPref(context, "ThreeMonthsActive", false)
                    val stageIndex = WidgetDataHelper.getIntPref(context, "ThreeMonthsStageIndex", 0).coerceIn(0, 3)
                    val threeMonthsProgress = WidgetDataHelper.getIntPref(context, "ThreeMonthsProgress", 0).coerceIn(0, 100)
                    val threeMonthsLabel = WidgetDataHelper.getStringPref(context, "ThreeMonthsDayLabel", "Üç Aylar Takvimi")
                    val voluntaryFastCount = WidgetDataHelper.getIntPref(context, "VoluntaryFastCount", 0)
                    val ramadanActive = WidgetDataHelper.getBooleanPref(context, "RamadanActive", false)

                    val upcomingJson = WidgetDataHelper.getStringPref(context, "UpcomingReligiousDaysJson", "")
                    val upcomingList = SeasonalWidgetCanvasRenderer.parseUpcomingReligiousDays(context, upcomingJson)

                    views.setTextViewText(R.id.widget_rel_hijri, hijriDisplay)
                    val sub = if (gregDisplay.isNotEmpty()) "$gregDisplay • $threeMonthsLabel" else threeMonthsLabel
                    views.setTextViewText(R.id.widget_rel_greg, sub)
                    views.setTextViewText(
                        R.id.widget_rel_days_badge,
                        if (daysLeft <= 0) "BU GECE" else "$daysLeft GÜN"
                    )

                    val renderData = SeasonalReligiousDaysWidgetData(
                        threeMonthsActive = threeMonthsActive,
                        stageIndex = stageIndex,
                        threeMonthsProgress = threeMonthsProgress,
                        threeMonthsLabel = threeMonthsLabel,
                        voluntaryFastCount = voluntaryFastCount,
                        upcomingDays = upcomingList
                    )
                    val lightBmp = SeasonalWidgetCanvasRenderer.drawReligiousDaysBitmap(renderData, isDark = false)
                    val darkBmp = SeasonalWidgetCanvasRenderer.drawReligiousDaysBitmap(renderData, isDark = true)
                    if (lightBmp != null && darkBmp != null) {
                        views.setImageViewBitmap(R.id.widget_image_light, lightBmp)
                        views.setImageViewBitmap(R.id.widget_image_dark, darkBmp)
                    }

                    val defaultTab = when {
                        ramadanActive -> 2
                        threeMonthsActive -> 1
                        else -> 0
                    }
                    views.setOnClickPendingIntent(
                        R.id.widget_root_layout,
                        WidgetDataHelper.createWidgetLaunchPendingIntent(
                            context = context,
                            requestCode = 121,
                            deepLinkUri = "zikirce://namaz?tab=$defaultTab",
                            route = "/namaz?tab=$defaultTab"
                        )
                    )
                    views.setOnClickPendingIntent(
                        R.id.widget_btn_calendar,
                        WidgetDataHelper.createWidgetLaunchPendingIntent(
                            context = context,
                            requestCode = 124,
                            deepLinkUri = "zikirce://namaz?tab=0",
                            route = "/namaz?tab=0"
                        )
                    )
                    views.setOnClickPendingIntent(
                        R.id.widget_btn_three_months,
                        WidgetDataHelper.createWidgetLaunchPendingIntent(
                            context = context,
                            requestCode = 125,
                            deepLinkUri = "zikirce://namaz?tab=1",
                            route = "/namaz?tab=1"
                        )
                    )
                    views.setOnClickPendingIntent(
                        R.id.widget_btn_ramadan,
                        WidgetDataHelper.createWidgetLaunchPendingIntent(
                            context = context,
                            requestCode = 126,
                            deepLinkUri = "zikirce://namaz?tab=2",
                            route = "/namaz?tab=2"
                        )
                    )

                    appWidgetManager.updateAppWidget(appWidgetId, views)
                } catch (e: Exception) {
                    Log.w(TAG, "updateWidget error", e)
                }
            }
        }
    }
}
