package com.akarworks.zikirce.widgets

import android.app.ActivityOptions
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.database.sqlite.SQLiteDatabase
import android.net.Uri
import android.os.Build
import android.util.Log
import com.akarworks.zikirce.MainActivity
import java.util.Calendar
import java.util.Locale

data class WidgetPrayerTimes(
    val imsak: String = "04:12",
    val gunes: String = "05:48",
    val ogle: String = "13:08",
    val ikindi: String = "16:54",
    val aksam: String = "20:18",
    val yatsi: String = "21:46",
    val hijriDay: String = "",
    val hijriMonth: String = "",
    val hijriYear: String = ""
)

data class NextPrayerResult(
    val name: String,
    val timeStr: String,
    val timeMillis: Long,
    val remainingMs: Long,
    val progressPercent: Int
)

data class WidgetStatsData(
    var todayZikirCount: Int = 0,
    var zikirDailyGoal: Int = 100,
    var streakCount: Int = 0,
    var isCompletedToday: Boolean = false,
    var isGoldCompletedToday: Boolean = false,
    var weeklyDhikrCounts: List<Int> = listOf(0, 0, 0, 0, 0, 0, 0),
    var activeDatesInWeek: Set<String> = emptySet()
)

data class WidgetKulliyatBook(
    val id: String,
    val title: String,
    val author: String,
    val category: String,
    val currentPage: Int,
    val totalPages: Int,
    val progressPercent: Int,
    val paletteIndex: Int,
    val hasStarted: Boolean
)

data class WidgetKulliyatData(
    val lastBookId: String,
    val lastBookTitle: String,
    val lastBookAuthor: String,
    val lastBookCategory: String,
    val lastBookPage: Int,
    val lastBookTotalPages: Int,
    val lastBookPercent: Int,
    val lastBookPaletteIndex: Int,
    val lastBookReference: String,
    val startedCount: Int,
    val totalBooksCount: Int,
    val bookmarksCount: Int,
    val highlightsCount: Int,
    val shelfBooks: List<WidgetKulliyatBook>
)

object WidgetDataHelper {
    private const val TAG = "WidgetDataHelper"
    const val HOME_WIDGET_LAUNCH_ACTION = "es.antonborri.home_widget.action.LAUNCH"

    fun createWidgetLaunchPendingIntent(
        context: Context,
        requestCode: Int,
        deepLinkUri: String,
        route: String
    ): PendingIntent {
        val uriWithHomeWidget = when {
            deepLinkUri.contains("homeWidget") -> deepLinkUri
            deepLinkUri.contains("?") -> "$deepLinkUri&homeWidget"
            else -> "$deepLinkUri?homeWidget"
        }

        val openIntent = Intent(context, MainActivity::class.java).apply {
            action = HOME_WIDGET_LAUNCH_ACTION
            data = Uri.parse(uriWithHomeWidget)
            putExtra("route", route)
            addFlags(
                Intent.FLAG_ACTIVITY_NEW_TASK or
                    Intent.FLAG_ACTIVITY_CLEAR_TOP or
                    Intent.FLAG_ACTIVITY_SINGLE_TOP
            )
        }

        val flags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        } else {
            PendingIntent.FLAG_UPDATE_CURRENT
        }

        if (Build.VERSION.SDK_INT >= 34) {
            val options = ActivityOptions.makeBasic()
            if (Build.VERSION.SDK_INT >= 35) {
                options.setPendingIntentCreatorBackgroundActivityStartMode(
                    ActivityOptions.MODE_BACKGROUND_ACTIVITY_START_ALLOWED
                )
            } else {
                @Suppress("DEPRECATION")
                options.pendingIntentBackgroundActivityStartMode =
                    ActivityOptions.MODE_BACKGROUND_ACTIVITY_START_ALLOWED
            }
            return PendingIntent.getActivity(context, requestCode, openIntent, flags, options.toBundle())
        }
        return PendingIntent.getActivity(context, requestCode, openIntent, flags)
    }

    fun calculateHijri(cal: Calendar = Calendar.getInstance(), offsetDays: Int = 0): Triple<String, String, String> =
        DiyanetHijriCalendarHelper.calculateHijri(cal, offsetDays)

    fun translateHijriMonth(raw: String): String {
        val lower = raw.lowercase(Locale.ROOT).trim()
        if (lower.contains("muharram") || lower.contains("muharrem")) return "Muharrem"
        if (lower.contains("safar") || lower.contains("safer")) return "Safer"
        if (lower.contains("rabi") && (lower.contains("awwal") || lower.contains("evvel") || lower.contains("1") || (lower.contains("i") && !lower.contains("ii")))) {
            return "Rebiülevvel"
        }
        if (lower.contains("rabi") && (lower.contains("thani") || lower.contains("ahir") || lower.contains("sani") || lower.contains("2") || lower.contains("ii"))) {
            return "Rebiülahir"
        }
        if (lower.contains("jumada") || lower.contains("cemazi")) {
            if (lower.contains("awwal") || lower.contains("evvel") || lower.contains("ula") || lower.contains("1") || (lower.contains("i") && !lower.contains("ii"))) {
                return "Cemaziyelevvel"
            }
            return "Cemaziyelahir"
        }
        if (lower.contains("rajab") || lower.contains("recep")) return "Recep"
        if (lower.contains("sha'ban") || lower.contains("shaban") || lower.contains("saban") || lower.contains("şaban") || lower.contains("sha’ban") || lower.contains("shaaban")) return "Şaban"
        if (lower.contains("ramad") || lower.contains("ramazan")) return "Ramazan"
        if (lower.contains("shawwal") || lower.contains("sevval") || lower.contains("şevval")) return "Şevval"
        if (lower.contains("qad") || lower.contains("kade") || lower.contains("qi'dah") || lower.contains("qidah") || lower.contains("zilkade")) return "Zilkade"
        if (lower.contains("hij") || lower.contains("hicce") || lower.contains("hijjah") || lower.contains("zilhicce")) return "Zilhicce"
        return raw
    }

    fun getPrefs(context: Context): SharedPreferences =
        context.getSharedPreferences("HomeWidgetPreferences", Context.MODE_PRIVATE)

    fun getStringPref(context: Context, key: String, defaultValue: String): String {
        val hwPrefs = context.getSharedPreferences("HomeWidgetPreferences", Context.MODE_PRIVATE)
        if (hwPrefs.contains(key)) hwPrefs.getString(key, null)?.let { return it }

        val flutterPrefs = context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
        if (flutterPrefs.contains("flutter.$key")) flutterPrefs.getString("flutter.$key", null)?.let { return it }
        if (flutterPrefs.contains(key)) flutterPrefs.getString(key, null)?.let { return it }

        val defPrefs = android.preference.PreferenceManager.getDefaultSharedPreferences(context)
        if (defPrefs.contains(key)) defPrefs.getString(key, null)?.let { return it }
        return defaultValue
    }

    fun saveStringPref(context: Context, key: String, value: String) {
        context.getSharedPreferences("HomeWidgetPreferences", Context.MODE_PRIVATE)
            .edit().putString(key, value).apply()
        context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
            .edit().putString("flutter.$key", value).putString(key, value).apply()
    }

    fun getIntPref(context: Context, key: String, defaultValue: Int): Int {
        val hwPrefs = context.getSharedPreferences("HomeWidgetPreferences", Context.MODE_PRIVATE)
        if (hwPrefs.contains(key)) {
            try { return hwPrefs.getInt(key, defaultValue) } catch (e: Exception) { Log.w(TAG, "hw int read $key", e) }
            try { return hwPrefs.getString(key, "")?.toIntOrNull() ?: defaultValue } catch (e: Exception) { Log.w(TAG, "hw str int read $key", e) }
        }
        val flutterPrefs = context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
        if (flutterPrefs.contains("flutter.$key")) {
            try { return flutterPrefs.getInt("flutter.$key", defaultValue) } catch (e: Exception) { Log.w(TAG, "fl int read $key", e) }
            try { return flutterPrefs.getLong("flutter.$key", defaultValue.toLong()).toInt() } catch (e: Exception) { Log.w(TAG, "fl long read $key", e) }
            try { return flutterPrefs.getString("flutter.$key", "")?.toIntOrNull() ?: defaultValue } catch (e: Exception) { Log.w(TAG, "fl str int read $key", e) }
        }
        return defaultValue
    }

    fun getBooleanPref(context: Context, key: String, defaultValue: Boolean): Boolean {
        val hwPrefs = context.getSharedPreferences("HomeWidgetPreferences", Context.MODE_PRIVATE)
        if (hwPrefs.contains(key)) {
            try { return hwPrefs.getBoolean(key, defaultValue) } catch (e: Exception) { Log.w(TAG, "hw bool read $key", e) }
        }
        val flutterPrefs = context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
        if (flutterPrefs.contains("flutter.$key")) {
            try { return flutterPrefs.getBoolean("flutter.$key", defaultValue) } catch (e: Exception) { Log.w(TAG, "fl bool read $key", e) }
        }
        return defaultValue
    }

    fun calculateOfflinePrayerTimes(city: String, cal: Calendar = Calendar.getInstance()): WidgetPrayerTimes =
        WidgetPrayerTimesCalculator.calculateOfflinePrayerTimes(city, cal)

    fun getCachedPrayerTimes(context: Context, city: String, targetCal: Calendar = Calendar.getInstance()): WidgetPrayerTimes =
        WidgetPrayerTimesCalculator.getCachedPrayerTimes(context, city, targetCal)

    fun parseTimeMinutes(timeStr: String): Int =
        WidgetPrayerTimesCalculator.parseTimeMinutes(timeStr)

    fun calculateNextPrayer(times: WidgetPrayerTimes): NextPrayerResult =
        WidgetPrayerScheduleFormatter.calculateNextPrayer(times)

    fun formatRemainingTime(context: Context, remainingMs: Long): String =
        WidgetPrayerScheduleFormatter.formatRemainingTime(context, remainingMs)

    fun getLocalizedPrayerName(context: Context, prayerName: String): String =
        WidgetPrayerScheduleFormatter.getLocalizedPrayerName(context, prayerName)

    fun getDirectionalPrayerName(context: Context, prayerName: String): String =
        WidgetPrayerScheduleFormatter.getDirectionalPrayerName(context, prayerName)

    fun getCountdownColorHex(prayerName: String, totalMin: Double, elapsedMin: Double): String =
        WidgetPrayerScheduleFormatter.getCountdownColorHex(prayerName, totalMin, elapsedMin)

    fun getDatabase(context: Context, readOnly: Boolean = true): SQLiteDatabase? =
        WidgetDbStatsHelper.getDatabase(context, readOnly)

    fun fetchStatsFromDb(context: Context): WidgetStatsData =
        WidgetDbStatsHelper.fetchStatsFromDb(context)

    fun getKazaCountsFromDb(context: Context): Map<String, Int> =
        WidgetDbStatsHelper.getKazaCountsFromDb(context)

    fun decrementKazaInDb(context: Context, prayerName: String): Boolean =
        WidgetDbStatsHelper.decrementKazaInDb(context, prayerName)

    fun hasKazaCompletedToday(context: Context): Boolean =
        WidgetDbStatsHelper.hasKazaCompletedToday(context)

    fun getBookPaletteColors(paletteIndex: Int): IntArray =
        WidgetKulliyatDataHelper.getBookPaletteColors(paletteIndex)

    fun fetchKulliyatData(context: Context): WidgetKulliyatData =
        WidgetKulliyatDataHelper.fetchKulliyatData(context)
}
