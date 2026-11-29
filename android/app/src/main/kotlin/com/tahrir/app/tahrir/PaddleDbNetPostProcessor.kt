package com.tahrir.app.tahrir

import java.util.ArrayDeque
import kotlin.math.max
import kotlin.math.roundToInt

/**
 * Profile-driven DBNet connected-component extraction and high-confidence
 * layout skip-rectangle filtering for PP-DocLayout-S + PP-OCRv5.
 */
object PaddleDbNetPostProcessor {

    data class DetBox(val x1: Int, val y1: Int, val x2: Int, val y2: Int)

    data class SkipRect(val x1: Float, val y1: Float, val x2: Float, val y2: Float)

    data class DbNetConfig(
        val maxSide: Int = 1280,
        val boxThresh: Float = 0.42f,
        val thresh: Float = 0.25f,
        val skipScoreThreshold: Float = 0.55f
    )

    // Non-prose visual & margin decoration classes from PP-DocLayout-S (0..22).
    // Class 3 (number) is handled separately with stricter guardrails so inline
    // verse/footnote numbers inside prose are not accidentally swallowed.
    private val visualAndDecorationClasses = setOf(1, 7, 8, 13, 14, 15, 16, 18, 20, 21)

    fun extractBoxes(
        probMap: Array<FloatArray>,
        mapW: Int,
        mapH: Int,
        ratioX: Double,
        ratioY: Double,
        origW: Int,
        origH: Int,
        config: DbNetConfig = DbNetConfig()
    ): List<DetBox> {
        val thresh = config.thresh
        val boxThresh = config.boxThresh
        val visited = BooleanArray(mapW * mapH)
        val queue = ArrayDeque<Int>(256)
        val boxes = ArrayList<DetBox>()

        val dx = intArrayOf(1, -1, 0, 0)
        val dy = intArrayOf(0, 0, 1, -1)

        for (y in 0 until mapH) {
            for (x in 0 until mapW) {
                val startIdx = y * mapW + x
                if (visited[startIdx] || probMap[y][x] < thresh) continue

                visited[startIdx] = true
                queue.addLast(startIdx)

                var minX = x
                var maxX = x
                var minY = y
                var maxY = y
                var probSum = 0.0f
                var count = 0

                while (queue.isNotEmpty()) {
                    val cur = queue.removeFirst()
                    val cy = cur / mapW
                    val cx = cur % mapW
                    probSum += probMap[cy][cx]
                    count++

                    if (cx < minX) minX = cx
                    if (cx > maxX) maxX = cx
                    if (cy < minY) minY = cy
                    if (cy > maxY) maxY = cy

                    for (d in 0 until 4) {
                        val nx = cx + dx[d]
                        val ny = cy + dy[d]
                        if (nx in 0 until mapW && ny in 0 until mapH) {
                            val nIdx = ny * mapW + nx
                            if (!visited[nIdx] && probMap[ny][nx] >= thresh) {
                                visited[nIdx] = true
                                queue.addLast(nIdx)
                            }
                        }
                    }
                }

                val bw = maxX - minX + 1
                val bh = maxY - minY + 1
                val meanScore = if (count > 0) probSum / count else 0f
                // Allow narrow 2px+ short particles (ve, de, da, ki) while keeping noise filtered
                if (bw < 2 || bh < 2 || meanScore < boxThresh) continue

                // DBNet unclip expansion — preserve Turkish upper diacritics (Ş, Ç, İ, Ü, Ö, Ğ) and descenders
                val padX = max(3.0, max(bw * 0.04, bh * 0.35))
                val padY = max(2.5, bh * 0.42)

                val x1 = ((minX - padX) * ratioX).roundToInt().coerceIn(0, origW - 1)
                val y1 = ((minY - padY) * ratioY).roundToInt().coerceIn(0, origH - 1)
                val x2 = ((maxX + 1 + padX) * ratioX).roundToInt().coerceIn(x1 + 1, origW)
                val y2 = ((maxY + 1 + padY) * ratioY).roundToInt().coerceIn(y1 + 1, origH)
                boxes.add(DetBox(x1, y1, x2, y2))
            }
        }

        boxes.sortWith(compareBy<DetBox> { it.y1 }.thenBy { it.x1 })
        return boxes
    }

    fun buildSkipRects(
        layoutBoxes: List<Map<String, Any>>,
        skipScoreThreshold: Float = 0.55f,
        pageHeight: Int = 0
    ): List<SkipRect> {
        val rects = ArrayList<SkipRect>(8)
        for (box in layoutBoxes) {
            val classId = (box["classId"] as? Number)?.toInt() ?: continue
            val score = (box["score"] as? Number)?.toFloat() ?: 0f
            val x1 = (box["x1"] as? Number)?.toFloat() ?: continue
            val y1 = (box["y1"] as? Number)?.toFloat() ?: continue
            val x2 = (box["x2"] as? Number)?.toFloat() ?: continue
            val y2 = (box["y2"] as? Number)?.toFloat() ?: continue

            if (classId == 3) {
                // Only skip standalone page-number boxes in top/bottom margin bands with high confidence
                val cy = (y1 + y2) * 0.5f
                val inMargin = pageHeight <= 0 || cy <= pageHeight * 0.10f || cy >= pageHeight * 0.90f
                if (!inMargin || score < max(skipScoreThreshold, 0.70f)) continue
            } else if (classId !in visualAndDecorationClasses || score < skipScoreThreshold) {
                continue
            }

            rects.add(SkipRect(x1 - 4f, y1 - 4f, x2 + 4f, y2 + 4f))
        }
        return rects
    }

    fun isCenterInAnySkipRect(cx: Float, cy: Float, skipRects: List<SkipRect>): Boolean {
        for (r in skipRects) {
            if (cx in r.x1..r.x2 && cy in r.y1..r.y2) return true
        }
        return false
    }

    fun filterBoxesOutsideSkipRegions(
        detBoxes: List<DetBox>,
        layoutBoxes: List<Map<String, Any>>,
        skipScoreThreshold: Float,
        pageHeight: Int
    ): List<DetBox> {
        val skipRects = buildSkipRects(
            layoutBoxes = layoutBoxes,
            skipScoreThreshold = skipScoreThreshold,
            pageHeight = pageHeight
        )
        return detBoxes.filter { box ->
            val cropW = box.x2 - box.x1
            val cropH = box.y2 - box.y1
            if (cropW < 6 || cropH < 6) return@filter false
            val cx = (box.x1 + box.x2) * 0.5f
            val cy = (box.y1 + box.y2) * 0.5f
            !isCenterInAnySkipRect(cx, cy, skipRects)
        }
    }
}
