package com.akarworks.zikirce.widgets

import android.content.Context
import android.graphics.Color
import android.util.Log
import org.json.JSONArray
import org.json.JSONObject
import kotlin.math.roundToInt

object WidgetKulliyatDataHelper {
    private const val TAG = "WidgetKulliyatHelper"

    private val bookPalettes: Array<IntArray> = arrayOf(
        intArrayOf(Color.parseColor("#123F30"), Color.parseColor("#0A241B"), Color.parseColor("#D4AF37"), Color.parseColor("#0E3226")),
        intArrayOf(Color.parseColor("#4E141C"), Color.parseColor("#2B090E"), Color.parseColor("#E5C158"), Color.parseColor("#3B0E15")),
        intArrayOf(Color.parseColor("#162944"), Color.parseColor("#0C1728"), Color.parseColor("#DFB85C"), Color.parseColor("#102036")),
        intArrayOf(Color.parseColor("#1C1C20"), Color.parseColor("#0F0F12"), Color.parseColor("#D4AF37"), Color.parseColor("#141417")),
        intArrayOf(Color.parseColor("#523214"), Color.parseColor("#301C0A"), Color.parseColor("#F0C96B"), Color.parseColor("#3F250E")),
        intArrayOf(Color.parseColor("#134047"), Color.parseColor("#0A2327"), Color.parseColor("#D6B45A"), Color.parseColor("#0E3136")),
        intArrayOf(Color.parseColor("#3B1A3D"), Color.parseColor("#200D22"), Color.parseColor("#E2BE62"), Color.parseColor("#2C122E")),
        intArrayOf(Color.parseColor("#4A3321"), Color.parseColor("#2A1C11"), Color.parseColor("#E6C675"), Color.parseColor("#382618"))
    )

    fun getBookPaletteColors(paletteIndex: Int): IntArray =
        bookPalettes[paletteIndex.coerceIn(0, bookPalettes.lastIndex)]

    private fun defaultShelfBooks(lastMushafPage: Int): List<WidgetKulliyatBook> {
        val mushafStarted = lastMushafPage > 1
        val mushafPct = if (mushafStarted) ((lastMushafPage * 100.0) / 604.0).roundToInt().coerceIn(1, 100) else 0
        return listOf(
            WidgetKulliyatBook("book_mushaf", "Kur’ân-ı Kerîm", "Diyanet Mushafları İnceleme Kurulu", "Kur’ân-ı Kerîm", lastMushafPage, 604, mushafPct, 0, mushafStarted),
            WidgetKulliyatBook("book_meal_diyanet", "Diyanet Meâli", "Türkiye Diyanet Vakfı Heyeti", "Meâller", 1, 604, 0, 4, false),
            WidgetKulliyatBook("book_tafseer_kuran_yolu", "Kur’ân Yolu", "Karaman, Çağrıcı, Dönmez, Gümüş", "Tefsirler", 1, 6236, 0, 2, false),
            WidgetKulliyatBook("book_hadith_buhari", "Sahîh-i Buhârî", "İmam Muhammed b. İsmâil el-Buhârî", "Kütüb-i Sitte & Hadis", 1, 7563, 0, 1, false),
            WidgetKulliyatBook("book_hadith_riyazus_salihin", "Riyâzü’s-Sâlihîn", "İmam Muhyiddîn en-Nevevî", "Kütüb-i Sitte & Hadis", 1, 1896, 0, 5, false),
            WidgetKulliyatBook("book_risale_sozler", "Sözler", "Bediüzzaman Said Nursî", "Risale-i Nur Külliyatı", 1, 812, 0, 1, false)
        )
    }

    private fun parseShelfFromSummaryJson(shelfJson: String): List<WidgetKulliyatBook> {
        if (shelfJson.isEmpty()) return emptyList()
        val list = mutableListOf<WidgetKulliyatBook>()
        try {
            val arr = JSONArray(shelfJson)
            for (i in 0 until arr.length()) {
                val obj = arr.optJSONObject(i) ?: continue
                val curPage = obj.optInt("p", 1).coerceAtLeast(1)
                val pct = obj.optInt("pct", 0).coerceIn(0, 100)
                list.add(
                    WidgetKulliyatBook(
                        id = obj.optString("id", "book_$i"),
                        title = obj.optString("t", "İslâmî Eser"),
                        author = obj.optString("a", ""),
                        category = obj.optString("c", "Külliyat"),
                        currentPage = curPage,
                        totalPages = obj.optInt("tp", 604).coerceAtLeast(1),
                        progressPercent = pct,
                        paletteIndex = obj.optInt("pal", i % 8).coerceIn(0, 7),
                        hasStarted = obj.optBoolean("st", curPage > 1 || pct > 0)
                    )
                )
            }
        } catch (e: Exception) {
            Log.w(TAG, "parseShelfFromSummaryJson error", e)
        }
        return list
    }

    private fun parseShelfFromFullBookshelfJson(rawBookshelf: String, defaultShelf: List<WidgetKulliyatBook>, lastMushafPage: Int): List<WidgetKulliyatBook> {
        if (rawBookshelf.isEmpty()) return emptyList()
        val list = mutableListOf<WidgetKulliyatBook>()
        try {
            val arr = JSONArray(rawBookshelf)
            val savedMap = mutableMapOf<String, JSONObject>()
            for (i in 0 until arr.length()) {
                val item = arr.optJSONObject(i) ?: continue
                val id = item.optString("id", "")
                if (id.isNotEmpty()) savedMap[id] = item
            }
            for (def in defaultShelf) {
                val s = savedMap[def.id]
                if (s == null) {
                    list.add(def)
                    continue
                }
                val tot = s.optInt("totalPages", def.totalPages).coerceAtLeast(1)
                var cur = s.optInt("currentPage", def.currentPage).coerceIn(1, tot)
                var st = s.optBoolean("hasStartedReading", def.hasStarted)
                if (def.id == "book_mushaf" && lastMushafPage > cur) {
                    cur = lastMushafPage
                    st = true
                }
                val pct = if (st) ((cur * 100.0) / tot.toDouble()).roundToInt().coerceIn(1, 100) else 0
                list.add(def.copy(currentPage = cur, totalPages = tot, progressPercent = pct, paletteIndex = s.optInt("paletteIndex", def.paletteIndex).coerceIn(0, 7), hasStarted = st))
            }
        } catch (e: Exception) {
            Log.w(TAG, "parseShelfFromFullBookshelfJson error", e)
        }
        return list
    }

    fun fetchKulliyatData(context: Context): WidgetKulliyatData {
        val lastMushafPage = WidgetDataHelper.getIntPref(context, "LastReadPage", 1).coerceIn(1, 604)
        val defaultShelf = defaultShelfBooks(lastMushafPage)
        var shelfBooks = parseShelfFromSummaryJson(WidgetDataHelper.getStringPref(context, "KulliyatShelfBooksJson", ""))
        if (shelfBooks.isEmpty()) {
            shelfBooks = parseShelfFromFullBookshelfJson(
                WidgetDataHelper.getStringPref(context, "zikirce_tahrir_bookshelf_v2", ""),
                defaultShelf,
                lastMushafPage
            )
        }
        if (shelfBooks.isEmpty()) shelfBooks = defaultShelf

        val fallbackActive = shelfBooks.firstOrNull { it.hasStarted } ?: shelfBooks.first()
        val lastBookPage = WidgetDataHelper.getIntPref(context, "KulliyatLastBookPage", fallbackActive.currentPage).coerceAtLeast(1)
        val lastBookTotalPages = WidgetDataHelper.getIntPref(context, "KulliyatLastBookTotalPages", fallbackActive.totalPages).coerceAtLeast(1)

        return WidgetKulliyatData(
            lastBookId = WidgetDataHelper.getStringPref(context, "KulliyatLastBookId", fallbackActive.id),
            lastBookTitle = WidgetDataHelper.getStringPref(context, "KulliyatLastBookTitle", fallbackActive.title),
            lastBookAuthor = WidgetDataHelper.getStringPref(context, "KulliyatLastBookAuthor", fallbackActive.author),
            lastBookCategory = WidgetDataHelper.getStringPref(context, "KulliyatLastBookCategory", fallbackActive.category),
            lastBookPage = lastBookPage,
            lastBookTotalPages = lastBookTotalPages,
            lastBookPercent = WidgetDataHelper.getIntPref(context, "KulliyatLastBookPercent", fallbackActive.progressPercent).coerceIn(0, 100),
            lastBookPaletteIndex = WidgetDataHelper.getIntPref(context, "KulliyatLastBookPaletteIndex", fallbackActive.paletteIndex).coerceIn(0, 7),
            lastBookReference = WidgetDataHelper.getStringPref(context, "KulliyatLastBookReference", "Sayfa $lastBookPage / $lastBookTotalPages"),
            startedCount = WidgetDataHelper.getIntPref(context, "KulliyatStartedCount", shelfBooks.count { it.hasStarted }).coerceAtLeast(0),
            totalBooksCount = WidgetDataHelper.getIntPref(context, "KulliyatTotalBooksCount", 24).coerceAtLeast(shelfBooks.size),
            bookmarksCount = WidgetDataHelper.getIntPref(context, "KulliyatBookmarksCount", 0).coerceAtLeast(0),
            highlightsCount = WidgetDataHelper.getIntPref(context, "KulliyatHighlightsCount", 0).coerceAtLeast(0),
            shelfBooks = shelfBooks
        )
    }
}
