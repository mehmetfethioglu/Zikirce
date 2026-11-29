package com.tahrir.app.tahrir

import ai.onnxruntime.OnnxTensor
import ai.onnxruntime.OrtEnvironment
import ai.onnxruntime.OrtSession
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Color
import java.io.Closeable
import java.io.File
import java.nio.FloatBuffer
import java.util.ArrayDeque
import kotlin.math.ceil
import kotlin.math.max
import kotlin.math.min
import kotlin.math.roundToInt

/**
 * On-device Apache 2.0 inference engine for `PP-DocLayout-S` (23 layout classes) +
 * `PP-OCRv5 Mobile` (`det` + `latin_rec` + `arabic_rec`) via Microsoft ONNX Runtime.
 */
class PaddleOnnxOcrEngine : Closeable {

    private data class SessionEntry(val path: String, val session: OrtSession)
    private data class CrnnResult(val text: String, val confidence: Float)

    private val lock = Any()
    private val ortEnv: OrtEnvironment by lazy { OrtEnvironment.getEnvironment() }

    private var layoutEntry: SessionEntry? = null
    private var detEntry: SessionEntry? = null
    private var latinRecEntry: SessionEntry? = null
    private var arabicRecEntry: SessionEntry? = null
    private val dictCache = HashMap<String, List<String>>()

    fun recognizePage(
        imagePath: String,
        layoutModelPath: String,
        detModelPath: String,
        latinRecModelPath: String,
        latinDictPath: String,
        arabicRecModelPath: String,
        arabicDictPath: String,
        layoutScoreThreshold: Double = 0.35,
        dbNetConfig: PaddleDbNetPostProcessor.DbNetConfig = PaddleDbNetPostProcessor.DbNetConfig()
    ): Map<String, Any> {
        val imageFile = File(imagePath)
        if (!imageFile.exists()) {
            throw IllegalArgumentException("Image file does not exist: $imagePath")
        }

        val bitmap = BitmapFactory.decodeFile(imagePath)
            ?: throw IllegalStateException("Failed to decode bitmap: $imagePath")

        try {
            val origW = bitmap.width
            val origH = bitmap.height
            if (origW <= 0 || origH <= 0) {
                return emptyMap()
            }

            synchronized(lock) {
                val layoutBoxes = runDocLayout(bitmap, layoutModelPath, layoutScoreThreshold.toFloat())
                val detBoxes = runDbNetDetection(bitmap, detModelPath, dbNetConfig)
                val activeBoxes = PaddleDbNetPostProcessor.filterBoxesOutsideSkipRegions(
                    detBoxes, layoutBoxes, dbNetConfig.skipScoreThreshold, origH
                )
                val latinDict = getOrLoadDict(latinDictPath)
                val latinSession = getOrCreateSession(latinRecModelPath, latinRecEntry) { latinRecEntry = it }
                var arabicDict: List<String>? = null
                var arabicSession: OrtSession? = null

                val recognizedLines = ArrayList<Map<String, Any>>(activeBoxes.size)
                var confSum = 0.0
                var confCount = 0

                for (box in activeBoxes) {
                    val cropBitmap = Bitmap.createBitmap(bitmap, box.x1, box.y1, box.x2 - box.x1, box.y2 - box.y1)
                    try {
                        val latinRes = runCrnnRecognition(cropBitmap, latinSession, latinDict)
                        var bestText = latinRes.text
                        var bestConf = latinRes.confidence
                        var isArabic = false
                        if (bestText.isBlank() || (bestConf < 0.52f && hasLowAlphaRatio(bestText))) {
                            val aSession = arabicSession ?: getOrCreateSession(arabicRecModelPath, arabicRecEntry) {
                                arabicRecEntry = it
                            }.also { arabicSession = it }
                            val aDict = arabicDict ?: getOrLoadDict(arabicDictPath).also { arabicDict = it }
                            val arabicRes = runCrnnRecognition(cropBitmap, aSession, aDict)
                            if (arabicRes.text.isNotBlank() && (bestText.isBlank() ||
                                (arabicRes.confidence > bestConf + 0.03f && containsArabicCodePoint(arabicRes.text)))) {
                                bestText = arabicRes.text
                                bestConf = arabicRes.confidence
                                isArabic = containsArabicCodePoint(arabicRes.text)
                            }
                        }
                        if (bestText.isNotBlank()) {
                            recognizedLines.add(
                                mapOf(
                                    "text" to bestText, "confidence" to bestConf.toDouble(),
                                    "x1" to box.x1.toDouble(), "y1" to box.y1.toDouble(),
                                    "x2" to box.x2.toDouble(), "y2" to box.y2.toDouble(),
                                    "isArabic" to isArabic
                                )
                            )
                            confSum += bestConf
                            confCount++
                        }
                    } finally {
                        cropBitmap.recycle()
                    }
                }
                val avgConf = if (confCount > 0) confSum / confCount else 0.0
                return mapOf(
                    "layoutBoxes" to layoutBoxes, "lines" to recognizedLines,
                    "imageWidth" to origW, "imageHeight" to origH, "averageConfidence" to avgConf
                )
            }
        } finally {
            bitmap.recycle()
        }
    }

    private fun runDocLayout(
        bitmap: Bitmap,
        modelPath: String,
        scoreThreshold: Float
    ): List<Map<String, Any>> {
        val session = getOrCreateSession(modelPath, layoutEntry) { layoutEntry = it }
        val origW = bitmap.width
        val origH = bitmap.height
        val targetSize = 480

        val resized = Bitmap.createScaledBitmap(bitmap, targetSize, targetSize, true)
        val inputBuffer = FloatBuffer.allocate(3 * targetSize * targetSize)
        try {
            val pixels = IntArray(targetSize * targetSize)
            resized.getPixels(pixels, 0, targetSize, 0, 0, targetSize, targetSize)

            val planeSize = targetSize * targetSize
            val mean = floatArrayOf(0.485f, 0.456f, 0.406f)
            val std = floatArrayOf(0.229f, 0.224f, 0.225f)

            for (i in 0 until planeSize) {
                val px = pixels[i]
                val r = (Color.red(px) / 255.0f - mean[0]) / std[0]
                val g = (Color.green(px) / 255.0f - mean[1]) / std[1]
                val b = (Color.blue(px) / 255.0f - mean[2]) / std[2]
                inputBuffer.put(i, r)
                inputBuffer.put(planeSize + i, g)
                inputBuffer.put(2 * planeSize + i, b)
            }
            inputBuffer.rewind()
        } finally {
            if (resized != bitmap) {
                resized.recycle()
            }
        }

        val scaleFactor = FloatBuffer.wrap(
            floatArrayOf(
                targetSize.toFloat() / origH.toFloat(),
                targetSize.toFloat() / origW.toFloat()
            )
        )

        val imageInputName = session.inputNames.firstOrNull { it.contains("image", ignoreCase = true) }
            ?: session.inputNames.elementAt(0)
        val scaleInputName = session.inputNames.firstOrNull { it.contains("scale", ignoreCase = true) }
            ?: session.inputNames.elementAtOrNull(1)

        OnnxTensor.createTensor(
            ortEnv,
            inputBuffer,
            longArrayOf(1, 3, targetSize.toLong(), targetSize.toLong())
        ).use { imgTensor ->
            val inputs = HashMap<String, OnnxTensor>(2)
            inputs[imageInputName] = imgTensor

            val scaleTensor = if (scaleInputName != null) {
                OnnxTensor.createTensor(ortEnv, scaleFactor, longArrayOf(1, 2)).also {
                    inputs[scaleInputName] = it
                }
            } else {
                null
            }

            try {
                session.run(inputs).use { result ->
                    val detsValue = result[0].value
                    val numDets = if (result.size() > 1) extractIntCount(result[1].value) else Int.MAX_VALUE

                    val rows: Array<FloatArray>? = when (detsValue) {
                        is Array<*> -> {
                            @Suppress("UNCHECKED_CAST")
                            detsValue as? Array<FloatArray>
                        }
                        else -> null
                    }
                    if (rows == null) return emptyList()

                    val limit = min(rows.size, max(0, numDets))
                    val out = ArrayList<Map<String, Any>>(limit)
                    for (i in 0 until limit) {
                        val row = rows[i]
                        if (row.size < 6) continue
                        val classId = row[0].roundToInt()
                        val score = row[1]
                        if (score < scoreThreshold) continue
                        val x1 = row[2].coerceIn(0f, origW.toFloat())
                        val y1 = row[3].coerceIn(0f, origH.toFloat())
                        val x2 = row[4].coerceIn(0f, origW.toFloat())
                        val y2 = row[5].coerceIn(0f, origH.toFloat())
                        if (x2 - x1 < 4f || y2 - y1 < 4f) continue
                        out.add(
                            mapOf(
                                "classId" to classId,
                                "score" to score.toDouble(),
                                "x1" to x1.toDouble(),
                                "y1" to y1.toDouble(),
                                "x2" to x2.toDouble(),
                                "y2" to y2.toDouble()
                            )
                        )
                    }
                    return out
                }
            } finally {
                scaleTensor?.close()
            }
        }
    }

    private fun runDbNetDetection(
        bitmap: Bitmap,
        modelPath: String,
        dbNetConfig: PaddleDbNetPostProcessor.DbNetConfig
    ): List<PaddleDbNetPostProcessor.DetBox> {
        val session = getOrCreateSession(modelPath, detEntry) { detEntry = it }
        val origW = bitmap.width
        val origH = bitmap.height
        val maxSide = dbNetConfig.maxSide.toDouble().coerceIn(640.0, 2048.0)
        val scale = if (max(origW, origH) > maxSide) {
            maxSide / max(origW, origH).toDouble()
        } else {
            1.0
        }

        val resizeW = max(32, ((origW * scale / 32.0).roundToInt() * 32))
        val resizeH = max(32, ((origH * scale / 32.0).roundToInt() * 32))
        val ratioX = origW.toDouble() / resizeW.toDouble()
        val ratioY = origH.toDouble() / resizeH.toDouble()

        val resized = Bitmap.createScaledBitmap(bitmap, resizeW, resizeH, true)
        val inputBuffer = FloatBuffer.allocate(3 * resizeH * resizeW)
        try {
            val pixels = IntArray(resizeW * resizeH)
            resized.getPixels(pixels, 0, resizeW, 0, 0, resizeW, resizeH)

            val planeSize = resizeW * resizeH
            // PP-OCRv5 det uses BGR order with ImageNet normalization
            val meanBgr = floatArrayOf(0.406f, 0.456f, 0.485f)
            val stdBgr = floatArrayOf(0.225f, 0.224f, 0.229f)

            for (i in 0 until planeSize) {
                val px = pixels[i]
                val b = (Color.blue(px) / 255.0f - meanBgr[0]) / stdBgr[0]
                val g = (Color.green(px) / 255.0f - meanBgr[1]) / stdBgr[1]
                val r = (Color.red(px) / 255.0f - meanBgr[2]) / stdBgr[2]
                inputBuffer.put(i, b)
                inputBuffer.put(planeSize + i, g)
                inputBuffer.put(2 * planeSize + i, r)
            }
            inputBuffer.rewind()
        } finally {
            if (resized != bitmap) {
                resized.recycle()
            }
        }

        val inputName = session.inputNames.first()
        OnnxTensor.createTensor(
            ortEnv,
            inputBuffer,
            longArrayOf(1, 3, resizeH.toLong(), resizeW.toLong())
        ).use { tensor ->
            session.run(mapOf(inputName to tensor)).use { result ->
                val raw = result[0].value
                @Suppress("UNCHECKED_CAST")
                val batch = raw as? Array<Array<Array<FloatArray>>> ?: return emptyList()
                val probMap = batch.firstOrNull()?.firstOrNull() ?: return emptyList()
                val mapH = probMap.size
                if (mapH == 0) return emptyList()
                val mapW = probMap[0].size

                return PaddleDbNetPostProcessor.extractBoxes(
                    probMap = probMap,
                    mapW = mapW,
                    mapH = mapH,
                    ratioX = ratioX,
                    ratioY = ratioY,
                    origW = origW,
                    origH = origH,
                    config = dbNetConfig
                )
            }
        }
    }

    private fun runCrnnRecognition(
        cropBitmap: Bitmap,
        session: OrtSession,
        dict: List<String>
    ): CrnnResult {
        val targetH = 48
        val ratio = cropBitmap.width.toDouble() / max(1, cropBitmap.height).toDouble()
        val targetW = ceil(targetH * ratio).toInt().coerceIn(48, 1280)

        val resized = Bitmap.createScaledBitmap(cropBitmap, targetW, targetH, true)
        val inputBuffer = FloatBuffer.allocate(3 * targetH * targetW)
        try {
            val pixels = IntArray(targetW * targetH)
            resized.getPixels(pixels, 0, targetW, 0, 0, targetW, targetH)
            val planeSize = targetW * targetH

            // PP-OCRv5 Rec uses BGR [-1, 1] normalization
            for (i in 0 until planeSize) {
                val px = pixels[i]
                val b = Color.blue(px) / 127.5f - 1.0f
                val g = Color.green(px) / 127.5f - 1.0f
                val r = Color.red(px) / 127.5f - 1.0f
                inputBuffer.put(i, b)
                inputBuffer.put(planeSize + i, g)
                inputBuffer.put(2 * planeSize + i, r)
            }
            inputBuffer.rewind()
        } finally {
            if (resized != cropBitmap) {
                resized.recycle()
            }
        }

        val inputName = session.inputNames.first()
        OnnxTensor.createTensor(
            ortEnv,
            inputBuffer,
            longArrayOf(1, 3, targetH.toLong(), targetW.toLong())
        ).use { tensor ->
            session.run(mapOf(inputName to tensor)).use { result ->
                val raw = result[0].value
                @Suppress("UNCHECKED_CAST")
                val batch = raw as? Array<Array<FloatArray>> ?: return CrnnResult("", 0f)
                val timeSteps = batch.firstOrNull() ?: return CrnnResult("", 0f)
                return decodeCtcGreedy(timeSteps, dict)
            }
        }
    }

    private fun decodeCtcGreedy(timeSteps: Array<FloatArray>, dict: List<String>): CrnnResult {
        if (timeSteps.isEmpty() || dict.isEmpty()) return CrnnResult("", 0f)

        val numClasses = timeSteps[0].size
        val hasTrailingSpace = numClasses >= dict.size + 2
        val sb = StringBuilder()
        var confSum = 0.0f
        var validCount = 0
        var lastIdx = -1

        for (step in timeSteps) {
            var maxIdx = 0
            var maxVal = Float.NEGATIVE_INFINITY
            for (c in step.indices) {
                if (step[c] > maxVal) {
                    maxVal = step[c]
                    maxIdx = c
                }
            }

            // Index 0 is CTC blank token
            if (maxIdx != 0 && maxIdx != lastIdx) {
                val dictIdx = maxIdx - 1
                if (dictIdx in dict.indices) {
                    sb.append(dict[dictIdx])
                    confSum += maxVal.coerceIn(0f, 1f)
                    validCount++
                } else if (hasTrailingSpace && maxIdx == dict.size + 1) {
                    sb.append(' ')
                    confSum += maxVal.coerceIn(0f, 1f)
                    validCount++
                }
            }
            lastIdx = maxIdx
        }

        val text = sb.toString().trim()
        val avgConf = if (validCount > 0) (confSum / validCount).coerceIn(0f, 1f) else 0f
        return CrnnResult(text, avgConf)
    }

    private fun extractIntCount(value: Any?): Int {
        return when (value) {
            is LongArray -> value.firstOrNull()?.toInt() ?: Int.MAX_VALUE
            is IntArray -> value.firstOrNull() ?: Int.MAX_VALUE
            is Array<*> -> {
                val first = value.firstOrNull()
                when (first) {
                    is LongArray -> first.firstOrNull()?.toInt() ?: Int.MAX_VALUE
                    is IntArray -> first.firstOrNull() ?: Int.MAX_VALUE
                    is Number -> first.toInt()
                    else -> Int.MAX_VALUE
                }
            }
            is Number -> value.toInt()
            else -> Int.MAX_VALUE
        }
    }

    private fun getOrCreateSession(
        path: String,
        cached: SessionEntry?,
        assign: (SessionEntry) -> Unit
    ): OrtSession {
        if (cached != null && cached.path == path) {
            return cached.session
        }
        cached?.session?.close()
        val threads = min(4, Runtime.getRuntime().availableProcessors().coerceAtLeast(2))
        val opts = OrtSession.SessionOptions().apply {
            setIntraOpNumThreads(threads)
            setOptimizationLevel(OrtSession.SessionOptions.OptLevel.ALL_OPT)
        }
        val created = opts.use { ortEnv.createSession(path, it) }
        val entry = SessionEntry(path, created)
        assign(entry)
        return created
    }

    private fun getOrLoadDict(ymlPath: String): List<String> {
        dictCache[ymlPath]?.let { return it }
        val content = File(ymlPath).readText(Charsets.UTF_8)
        val parsed = parseYamlCharacterDict(content)
        dictCache[ymlPath] = parsed
        return parsed
    }

    private fun parseYamlCharacterDict(ymlContent: String): List<String> {
        val tokens = ArrayList<String>(1024)
        var inDict = false
        for (rawLine in ymlContent.lineSequence()) {
            val trimmed = rawLine.trim()
            if (!inDict) {
                if (trimmed == "character_dict:" || trimmed.startsWith("character_dict:")) {
                    inDict = true
                }
                continue
            }
            if (!rawLine.startsWith(" ") && !rawLine.startsWith("\t") &&
                !trimmed.startsWith("-") && trimmed.isNotEmpty()
            ) {
                break
            }
            if (!trimmed.startsWith("-")) {
                if (trimmed.isEmpty()) continue
                break
            }
            var item = trimmed.substring(1).trimStart()
            if (item.isEmpty()) continue
            if (item.length >= 2 && item.startsWith("'") && item.endsWith("'")) {
                item = item.substring(1, item.length - 1).replace("''", "'")
            } else if (item.length >= 2 && item.startsWith("\"") && item.endsWith("\"")) {
                item = item.substring(1, item.length - 1)
                    .replace("\\\"", "\"")
                    .replace("\\\\", "\\")
            }
            tokens.add(item)
        }
        return tokens
    }

    private fun containsArabicCodePoint(text: String): Boolean {
        return text.any { ch -> ch in '\u0600'..'\u06FF' || ch in '\uFB50'..'\uFEFF' }
    }

    private fun hasLowAlphaRatio(text: String): Boolean {
        if (text.isBlank()) return true
        var letters = 0
        var nonSpace = 0
        for (ch in text) {
            if (!ch.isWhitespace()) {
                nonSpace++
                if (ch.isLetter()) letters++
            }
        }
        return nonSpace > 0 && letters.toDouble() / nonSpace.toDouble() < 0.45
    }

    override fun close() {
        synchronized(lock) {
            layoutEntry?.session?.close()
            layoutEntry = null
            detEntry?.session?.close()
            detEntry = null
            latinRecEntry?.session?.close()
            latinRecEntry = null
            arabicRecEntry?.session?.close()
            arabicRecEntry = null
            dictCache.clear()
        }
    }
}
