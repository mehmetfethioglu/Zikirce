package com.akarworks.zikirce.widgets

import android.content.Context
import android.database.sqlite.SQLiteDatabase
import android.util.Log
import java.io.File
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Date
import java.util.Locale
import kotlin.math.max

object WidgetDbStatsHelper {
    private const val TAG = "WidgetDbStatsHelper"

    fun getDatabase(context: Context, readOnly: Boolean = true): SQLiteDatabase? {
        val appFlutterDir = File(context.filesDir.parentFile, "app_flutter")
        val candidates = mutableListOf(
            File(appFlutterDir, "zikirce_app.sqlite"),
            File(appFlutterDir, "app_database.sqlite")
        )
        if (appFlutterDir.exists() && appFlutterDir.isDirectory) {
            appFlutterDir.listFiles { _, name -> name.endsWith(".sqlite") || name.endsWith(".db") }
                ?.filterNot { candidates.contains(it) }
                ?.let { candidates.addAll(it) }
        }
        candidates.add(File(context.filesDir, "zikirce_app.sqlite"))
        candidates.add(File(context.filesDir, "app_database.sqlite"))
        candidates.add(File(context.filesDir, "zikir.db"))

        for (f in candidates) {
            if (!f.exists() || f.length() <= 0) continue
            try {
                val flags = if (readOnly) {
                    SQLiteDatabase.OPEN_READONLY
                } else {
                    SQLiteDatabase.OPEN_READWRITE or SQLiteDatabase.ENABLE_WRITE_AHEAD_LOGGING
                }
                val db = SQLiteDatabase.openDatabase(f.absolutePath, null, flags)
                if (!readOnly) {
                    try {
                        db.enableWriteAheadLogging()
                    } catch (e: Exception) {
                        Log.w(TAG, "WAL enable skipped", e)
                    }
                }
                return db
            } catch (e: Exception) {
                Log.w(TAG, "openDatabase fallback to readonly for ${f.name}", e)
                try {
                    return SQLiteDatabase.openDatabase(f.absolutePath, null, SQLiteDatabase.OPEN_READONLY)
                } catch (roErr: Exception) {
                    Log.w(TAG, "readonly fallback failed for ${f.name}", roErr)
                }
            }
        }
        return null
    }

    private fun tableExists(db: SQLiteDatabase, tableName: String): Boolean {
        return try {
            db.rawQuery("SELECT 1 FROM sqlite_master WHERE type='table' AND name=?", arrayOf(tableName)).use {
                it.moveToFirst()
            }
        } catch (e: Exception) {
            Log.w(TAG, "tableExists error for $tableName", e)
            false
        }
    }

    private fun querySingleInt(db: SQLiteDatabase, sql: String, args: Array<String>?): Int? {
        return db.rawQuery(sql, args).use { cursor ->
            if (cursor.moveToFirst() && !cursor.isNull(0)) cursor.getInt(0) else null
        }
    }

    fun fetchStatsFromDb(context: Context): WidgetStatsData {
        val stats = WidgetStatsData(
            todayZikirCount = WidgetDataHelper.getIntPref(context, "TodayZikirCount", 0),
            streakCount = WidgetDataHelper.getIntPref(context, "CurrentStreak", 0),
            isGoldCompletedToday = WidgetDataHelper.getBooleanPref(context, "IsTodayGoldCompleted", false),
            zikirDailyGoal = WidgetDataHelper.getIntPref(context, "ZikirDailyGoal", 100)
        )
        val weeklyPrefStr = WidgetDataHelper.getStringPref(context, "WeeklyDhikrCounts", "")
        if (weeklyPrefStr.isNotEmpty()) {
            val parsed = weeklyPrefStr.split(",").mapNotNull { it.trim().toIntOrNull() }
            if (parsed.size == 7) stats.weeklyDhikrCounts = parsed
        }

        val todayStr = SimpleDateFormat("yyyy-MM-dd", Locale.US).format(Date())
        val db = getDatabase(context) ?: return stats

        try {
            var dbTodayCount = 0
            var foundToday = false
            if (tableExists(db, "zikir_logs")) {
                querySingleInt(db, "SELECT SUM(count) FROM zikir_logs WHERE date_str = ?", arrayOf(todayStr))?.let {
                    dbTodayCount += it
                    foundToday = true
                }
            }
            if (tableExists(db, "ZikirLog")) {
                querySingleInt(db, "SELECT SUM(CekilenMiktar) FROM ZikirLog WHERE date(Tarih, 'unixepoch', 'localtime') = ?", arrayOf(todayStr))?.let {
                    dbTodayCount += it
                    foundToday = true
                }
            }
            if (foundToday || dbTodayCount > 0) stats.todayZikirCount = dbTodayCount

            val weeklyCounts = mutableListOf<Int>()
            val activeDates = mutableSetOf<String>()
            val fmt = SimpleDateFormat("yyyy-MM-dd", Locale.US)
            for (i in 6 downTo 0) {
                val cal = Calendar.getInstance().apply { add(Calendar.DAY_OF_YEAR, -i) }
                val dStr = fmt.format(cal.time)
                var dayCount = 0
                if (tableExists(db, "zikir_logs")) {
                    dayCount += querySingleInt(db, "SELECT SUM(count) FROM zikir_logs WHERE date_str = ?", arrayOf(dStr)) ?: 0
                }
                if (tableExists(db, "ZikirLog")) {
                    dayCount += querySingleInt(db, "SELECT SUM(CekilenMiktar) FROM ZikirLog WHERE date(Tarih, 'unixepoch', 'localtime') = ?", arrayOf(dStr)) ?: 0
                }
                if (dayCount > 0) activeDates.add(dStr)
                weeklyCounts.add(dayCount)
            }
            if (weeklyCounts.any { it > 0 }) stats.weeklyDhikrCounts = weeklyCounts
            stats.activeDatesInWeek = activeDates

            if (tableExists(db, "user_streaks")) {
                querySingleInt(db, "SELECT current_streak FROM user_streaks LIMIT 1", null)?.let { stats.streakCount = it }
            } else if (tableExists(db, "UserStreak")) {
                querySingleInt(db, "SELECT CurrentStreak FROM UserStreak LIMIT 1", null)?.let { stats.streakCount = it }
            }
            stats.isCompletedToday = stats.todayZikirCount > 0 || activeDates.contains(todayStr)
        } catch (e: Exception) {
            Log.w(TAG, "fetchStatsFromDb error", e)
        } finally {
            try {
                db.close()
            } catch (e: Exception) {
                Log.w(TAG, "db close error", e)
            }
        }
        return stats
    }

    fun getKazaCountsFromDb(context: Context): Map<String, Int> {
        val result = mutableMapOf("Sabah" to 0, "Öğle" to 0, "İkindi" to 0, "Akşam" to 0, "Yatsı" to 0)
        for (k in result.keys) {
            result[k] = WidgetDataHelper.getIntPref(context, "KazaCount_$k", 0)
        }
        val db = getDatabase(context) ?: return result
        try {
            val sql = when {
                tableExists(db, "kaza_prayers") -> "SELECT prayer_type, total_count FROM kaza_prayers"
                tableExists(db, "KazaPrayer") -> "SELECT PrayerName, Count FROM KazaPrayer"
                else -> null
            }
            if (sql != null) {
                db.rawQuery(sql, null).use { cursor ->
                    while (cursor.moveToNext()) {
                        val name = cursor.getString(0)
                        val count = max(0, cursor.getInt(1))
                        if (result.containsKey(name)) result[name] = count
                    }
                }
            }
        } catch (e: Exception) {
            Log.w(TAG, "getKazaCountsFromDb error", e)
        } finally {
            try {
                db.close()
            } catch (e: Exception) {
                Log.w(TAG, "db close error", e)
            }
        }
        return result
    }

    fun decrementKazaInDb(context: Context, prayerName: String): Boolean {
        val db = getDatabase(context, readOnly = false) ?: return false
        var success = false
        try {
            db.beginTransaction()
            if (tableExists(db, "kaza_prayers")) {
                db.execSQL(
                    "UPDATE kaza_prayers SET total_count = MAX(0, total_count - 1), completed_count = completed_count + 1 WHERE prayer_type = ? AND total_count > 0",
                    arrayOf(prayerName)
                )
            }
            if (tableExists(db, "KazaPrayer")) {
                db.execSQL("UPDATE KazaPrayer SET Count = MAX(0, Count - 1) WHERE PrayerName = ?", arrayOf(prayerName))
            }
            if (tableExists(db, "kaza_melt_logs")) {
                db.execSQL(
                    "INSERT INTO kaza_melt_logs (prayer_type, melt_amount, timestamp) VALUES (?, 1, ?)",
                    arrayOf<Any>(prayerName, System.currentTimeMillis())
                )
            }
            db.setTransactionSuccessful()
            success = true
        } catch (e: Exception) {
            Log.w(TAG, "decrementKazaInDb error", e)
        } finally {
            try {
                db.endTransaction()
            } catch (e: Exception) {
                Log.w(TAG, "endTransaction error", e)
            }
            try {
                db.close()
            } catch (e: Exception) {
                Log.w(TAG, "db close error", e)
            }
        }

        val cur = WidgetDataHelper.getIntPref(context, "KazaCount_$prayerName", 1)
        val newCount = max(0, cur - 1)
        WidgetDataHelper.saveStringPref(context, "KazaCount_$prayerName", newCount.toString())
        try {
            context.getSharedPreferences("HomeWidgetPreferences", Context.MODE_PRIVATE)
                .edit().putInt("KazaCount_$prayerName", newCount).apply()
            context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
                .edit().putInt("flutter.KazaCount_$prayerName", newCount).apply()
        } catch (e: Exception) {
            Log.w(TAG, "kaza pref update error", e)
        }
        val todayStr = SimpleDateFormat("yyyy-MM-dd", Locale.US).format(Date())
        WidgetDataHelper.saveStringPref(context, "KazaLastCompletedDate", todayStr)
        return success
    }

    fun hasKazaCompletedToday(context: Context): Boolean {
        val todayStr = SimpleDateFormat("yyyy-MM-dd", Locale.US).format(Date())
        if (WidgetDataHelper.getStringPref(context, "KazaLastCompletedDate", "") == todayStr) return true

        val cal = Calendar.getInstance().apply {
            set(Calendar.HOUR_OF_DAY, 0)
            set(Calendar.MINUTE, 0)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
        }
        val db = getDatabase(context) ?: return false
        var hasToday = false
        try {
            if (tableExists(db, "kaza_melt_logs")) {
                db.rawQuery("SELECT id FROM kaza_melt_logs WHERE timestamp >= ? LIMIT 1", arrayOf(cal.timeInMillis.toString())).use {
                    hasToday = it.moveToFirst()
                }
            }
        } catch (e: Exception) {
            Log.w(TAG, "hasKazaCompletedToday error", e)
        } finally {
            try {
                db.close()
            } catch (e: Exception) {
                Log.w(TAG, "db close error", e)
            }
        }
        if (hasToday) WidgetDataHelper.saveStringPref(context, "KazaLastCompletedDate", todayStr)
        return hasToday
    }
}
