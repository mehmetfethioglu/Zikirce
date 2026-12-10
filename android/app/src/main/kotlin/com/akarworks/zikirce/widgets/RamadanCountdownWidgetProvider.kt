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
import org.json.JSONObject
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Locale

private data class WidgetReflection(
    val text: String,
    val source: String,
    val slotLabel: String
)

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
                WidgetAlarmScheduler.scheduleNextPrayerAlarm(context)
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
        WidgetAlarmScheduler.scheduleNextPrayerAlarm(context)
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
        private const val HEADER_OVERHEAD_DP = 104f
        private const val BITMAP_TARGET_WIDTH = 640

        private val slotLabelsTr = listOf("İmsak", "Güneş", "Öğle", "İkindi", "Akşam", "Yatsı")
        private val fallbackPoolTr = listOf(
            "Sahura kalkın, çünkü sahurda bereket vardır." to "Buhârî, Savm 20",
            "Allah'ım! Recep ve Şaban'ı bize mübarek kıl, bizi Ramazan'a ulaştır." to "Ahmed b. Hanbel",
            "Ey iman edenler! Oruç sizden öncekilere yazıldığı gibi size de yazıldı." to "Bakara, 183",
            "Kim inanarak ve sevabını umarak Ramazan orucunu tutarsa günahları bağışlanır." to "Buhârî, Îmân 28",
            "Oruçlunun iftar vaktinde yaptığı dua geri çevrilmez." to "İbn Mâce, Sıyâm 48",
            "Kullarım sana beni sorduklarında bil ki ben onlara çok yakınım." to "Bakara, 186",
            "Tan yerinin beyaz ipliği siyah iplikten seçilinceye kadar yiyin için." to "Bakara, 187",
            "Sabah namazının iki rekât sünneti dünyadan ve içindekilerden hayırlıdır." to "Müslim, Müsâfirîn 96",
            "Şüphesiz güçlükle beraber bir kolaylık vardır." to "İnşirah, 5",
            "Namazlara ve orta namaza devam edin; Allah'a gönülden boyun eğin." to "Bakara, 238",
            "Allah sabredenlerle beraberdir; sabır ve namazla yardım dileyin." to "Bakara, 153",
            "Kalpler ancak Allah'ı anmakla huzur bulur." to "Ra'd, 28"
        )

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

                    val reflection = resolveCurrentSlotReflection(context, cachedTimes)
                    views.setTextViewText(R.id.widget_ram_reflection_text, reflection.text)
                    views.setTextViewText(
                        R.id.widget_ram_reflection_source,
                        "${reflection.source} · ${reflection.slotLabel}"
                    )

                    val nowCal = Calendar.getInstance()
                    val hijriOffset = WidgetDataHelper.getIntPref(
                        context,
                        "HijriOffsetDays",
                        WidgetDataHelper.getIntPref(context, "HijriDateOffsetDays", 0)
                    ).coerceIn(-1, 1)
                    val hijriDisplay = WidgetDataHelper.getStringPref(context, "HijriDisplayDate", "").trim()
                    val hijriPart = if (DiyanetHijriCalendarHelper.isInOfficialRange(nowCal, hijriOffset) &&
                        cachedTimes.hijriDay.isNotEmpty() &&
                        cachedTimes.hijriMonth.isNotEmpty()
                    ) {
                        "${cachedTimes.hijriDay} ${cachedTimes.hijriMonth} ${cachedTimes.hijriYear}"
                    } else if (hijriDisplay.isNotEmpty()) {
                        hijriDisplay
                    } else {
                        "${fullData.currentDay} ${fullData.monthName} ${fullData.hijriYear}"
                    }
                    views.setTextViewText(R.id.widget_ram_meta_line, "$hijriPart · $city")

                    val imsakStr = WidgetDataHelper.getStringPref(context, "RamadanImsak", cachedTimes.imsak).ifEmpty { cachedTimes.imsak }
                    val iftarStr = WidgetDataHelper.getStringPref(context, "RamadanIftar", cachedTimes.aksam).ifEmpty { cachedTimes.aksam }
                    val remainingMs = computeRemainingMs(fullData.isRamadan, cachedTimes, imsakStr, iftarStr)

                    val targetRealtime = SystemClock.elapsedRealtime() + remainingMs
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                        views.setChronometerCountDown(R.id.widget_ram_chronometer, true)
                    }
                    views.setChronometer(R.id.widget_ram_chronometer, targetRealtime, null, true)

                    val bodyHeightDp = resolveBodyHeightDp(appWidgetManager, appWidgetId)
                    val bodyHeightPx = resolveTargetBodyHeight(appWidgetManager, appWidgetId, bodyHeightDp)
                    val lightBmp = TraditionalImsakiyeCanvasRenderer.drawTraditionalImsakiyeBitmap(
                        fullData,
                        isDark = false,
                        targetWidth = BITMAP_TARGET_WIDTH,
                        targetHeight = bodyHeightPx,
                        bodyHeightDp = bodyHeightDp
                    )
                    val darkBmp = TraditionalImsakiyeCanvasRenderer.drawTraditionalImsakiyeBitmap(
                        fullData,
                        isDark = true,
                        targetWidth = BITMAP_TARGET_WIDTH,
                        targetHeight = bodyHeightPx,
                        bodyHeightDp = bodyHeightDp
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

        private fun resolveCurrentSlotReflection(
            context: Context,
            cached: WidgetPrayerTimes
        ): WidgetReflection {
            val now = Calendar.getInstance()
            val nowMin = now.get(Calendar.HOUR_OF_DAY) * 60 + now.get(Calendar.MINUTE)
            val prayerMins = listOf(
                WidgetDataHelper.parseTimeMinutes(cached.imsak),
                WidgetDataHelper.parseTimeMinutes(cached.gunes),
                WidgetDataHelper.parseTimeMinutes(cached.ogle),
                WidgetDataHelper.parseTimeMinutes(cached.ikindi),
                WidgetDataHelper.parseTimeMinutes(cached.aksam),
                WidgetDataHelper.parseTimeMinutes(cached.yatsi)
            )
            var slotIdx = 5
            for (i in prayerMins.indices) {
                if (nowMin >= prayerMins[i]) {
                    slotIdx = i
                }
            }

            val todayStr = SimpleDateFormat("yyyy-MM-dd", Locale.US).format(now.time)
            val jsonStr = WidgetDataHelper.getStringPref(context, "PrayerSlotReflectionsJson", "")
            if (jsonStr.isNotEmpty()) {
                try {
                    val root = JSONObject(jsonStr)
                    if (root.optString("date", "") == todayStr) {
                        val slots = root.optJSONArray("slots")
                        if (slots != null && slotIdx in 0 until slots.length()) {
                            val obj = slots.getJSONObject(slotIdx)
                            val text = obj.optString("text", "")
                            val source = obj.optString("source", "")
                            val label = obj.optString("label", slotLabelsTr[slotIdx])
                            if (text.isNotEmpty() && source.isNotEmpty()) {
                                return WidgetReflection(text = text, source = source, slotLabel = label)
                            }
                        }
                    }
                } catch (_: Exception) {}
            }

            val dayOfYear = now.get(Calendar.DAY_OF_YEAR)
            val itemIdx = ((dayOfYear * 6) + slotIdx) % fallbackPoolTr.size
            val pair = fallbackPoolTr[itemIdx]
            return WidgetReflection(
                text = pair.first,
                source = pair.second,
                slotLabel = slotLabelsTr[slotIdx]
            )
        }

        private fun resolveBodyHeightDp(manager: AppWidgetManager, widgetId: Int): Float {
            val opts = manager.getAppWidgetOptions(widgetId)
            val maxH = opts?.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT, 540)?.toFloat() ?: 540f
            return (maxH - HEADER_OVERHEAD_DP).coerceIn(190f, 760f)
        }

        private fun resolveTargetBodyHeight(
            manager: AppWidgetManager,
            widgetId: Int,
            bodyHeightDp: Float
        ): Int {
            val opts = manager.getAppWidgetOptions(widgetId)
            val minW = opts?.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 320)?.toFloat() ?: 320f
            val ratio = if (minW > 120f) {
                (bodyHeightDp / minW).coerceIn(1.05f, 1.78f)
            } else {
                1.62f
            }
            return (BITMAP_TARGET_WIDTH * ratio).toInt().coerceIn(660, 1140)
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
        }

        private fun computeRemainingMs(
            ramadanActive: Boolean,
            cached: WidgetPrayerTimes,
            imsakStr: String,
            iftarStr: String
        ): Long {
            if (!ramadanActive) {
                return WidgetDataHelper.calculateNextPrayer(cached).remainingMs.coerceAtLeast(0L)
            }
            val now = Calendar.getInstance()
            val nowSec = now.get(Calendar.HOUR_OF_DAY) * 3600 + now.get(Calendar.MINUTE) * 60 + now.get(Calendar.SECOND)
            val imsakSec = WidgetDataHelper.parseTimeMinutes(imsakStr) * 60
            val iftarSec = WidgetDataHelper.parseTimeMinutes(iftarStr) * 60
            return if (nowSec in imsakSec until iftarSec) {
                ((iftarSec - nowSec).coerceAtLeast(0)) * 1000L
            } else {
                val remSec = if (nowSec < imsakSec) (imsakSec - nowSec) else (86400 - nowSec + imsakSec)
                remSec.coerceAtLeast(0) * 1000L
            }
        }
    }
}
