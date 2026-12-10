package com.akarworks.zikirce

import android.Manifest
import android.app.Activity
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.speech.RecognitionListener
import android.speech.RecognizerIntent
import android.speech.SpeechRecognizer
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/** Native Android SpeechRecognizer bridge for real-time Arabic (ar-SA) hifz evaluation. */
class HifzArabicSttBridge(private val activity: Activity) : EventChannel.StreamHandler {
    companion object {
        private const val REQ_AUDIO_PERMISSION = 4812
    }

    private val mainHandler = Handler(Looper.getMainLooper())
    private var eventSink: EventChannel.EventSink? = null
    private var speechRecognizer: SpeechRecognizer? = null
    private var pendingStartResult: MethodChannel.Result? = null
    private var pendingLocale: String = "ar-SA"

    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        eventSink = events
    }

    override fun onCancel(arguments: Any?) {
        eventSink = null
    }

    fun handleMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "isAvailable" -> {
                val available = try {
                    SpeechRecognizer.isRecognitionAvailable(activity)
                } catch (_: Exception) {
                    false
                }
                result.success(available)
            }
            "startListening" -> {
                val locale = call.argument<String>("locale") ?: "ar-SA"
                val granted = ContextCompat.checkSelfPermission(
                    activity,
                    Manifest.permission.RECORD_AUDIO
                ) == PackageManager.PERMISSION_GRANTED

                if (!granted) {
                    pendingStartResult = result
                    pendingLocale = locale
                    ActivityCompat.requestPermissions(
                        activity,
                        arrayOf(Manifest.permission.RECORD_AUDIO),
                        REQ_AUDIO_PERMISSION
                    )
                } else {
                    beginRecognition(locale, result)
                }
            }
            "stopListening" -> {
                mainHandler.post {
                    try {
                        speechRecognizer?.stopListening()
                    } catch (_: Exception) {}
                }
                result.success(null)
            }
            "cancel" -> {
                mainHandler.post {
                    try {
                        speechRecognizer?.cancel()
                    } catch (_: Exception) {}
                }
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ): Boolean {
        if (requestCode != REQ_AUDIO_PERMISSION) return false
        val pending = pendingStartResult
        pendingStartResult = null
        val granted = grantResults.isNotEmpty() && grantResults[0] == PackageManager.PERMISSION_GRANTED
        if (pending != null) {
            if (granted) {
                beginRecognition(pendingLocale, pending)
            } else {
                emitEvent(mapOf("type" to "error", "text" to "Mikrofon izni verilmedi.", "errorCode" to "permission_denied"))
                pending.success(false)
            }
        }
        return true
    }

    private fun beginRecognition(locale: String, result: MethodChannel.Result) {
        mainHandler.post {
            try {
                if (!SpeechRecognizer.isRecognitionAvailable(activity)) {
                    emitEvent(mapOf("type" to "error", "text" to "Konuşma tanıma servisi bulunamadı.", "errorCode" to "unavailable"))
                    result.success(false)
                    return@post
                }
                speechRecognizer?.destroy()
                val recognizer = SpeechRecognizer.createSpeechRecognizer(activity)
                recognizer.setRecognitionListener(object : RecognitionListener {
                    override fun onReadyForSpeech(params: Bundle?) {
                        emitEvent(mapOf("type" to "status", "text" to "listening"))
                    }

                    override fun onBeginningOfSpeech() {}

                    override fun onRmsChanged(rmsdB: Float) {
                        emitEvent(mapOf("type" to "rms", "rms" to rmsdB.toDouble()))
                    }

                    override fun onBufferReceived(buffer: ByteArray?) {}

                    override fun onEndOfSpeech() {
                        emitEvent(mapOf("type" to "status", "text" to "ended"))
                    }

                    override fun onError(error: Int) {
                        emitEvent(
                            mapOf(
                                "type" to "error",
                                "text" to mapSpeechError(error),
                                "errorCode" to error.toString()
                            )
                        )
                    }

                    override fun onResults(results: Bundle?) {
                        val list = results?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)
                        val text = list?.firstOrNull().orEmpty()
                        emitEvent(mapOf("type" to "final", "text" to text))
                    }

                    override fun onPartialResults(partialResults: Bundle?) {
                        val list = partialResults?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)
                        val text = list?.firstOrNull().orEmpty()
                        if (text.isNotEmpty()) {
                            emitEvent(mapOf("type" to "partial", "text" to text))
                        }
                    }

                    override fun onEvent(eventType: Int, params: Bundle?) {}
                })
                speechRecognizer = recognizer

                val intent = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH).apply {
                    putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL, RecognizerIntent.LANGUAGE_MODEL_FREE_FORM)
                    putExtra(RecognizerIntent.EXTRA_LANGUAGE, locale)
                    putExtra(RecognizerIntent.EXTRA_LANGUAGE_PREFERENCE, locale)
                    putExtra(RecognizerIntent.EXTRA_PARTIAL_RESULTS, true)
                    putExtra(RecognizerIntent.EXTRA_SPEECH_INPUT_COMPLETE_SILENCE_LENGTH_MILLIS, 3000L)
                }
                recognizer.startListening(intent)
                result.success(true)
            } catch (e: Exception) {
                emitEvent(mapOf("type" to "error", "text" to (e.message ?: "STT hatası"), "errorCode" to "exception"))
                result.success(false)
            }
        }
    }

    private fun emitEvent(payload: Map<String, Any>) {
        mainHandler.post { eventSink?.success(payload) }
    }

    private fun mapSpeechError(code: Int): String = when (code) {
        SpeechRecognizer.ERROR_AUDIO -> "Ses kaydı okunamadı."
        SpeechRecognizer.ERROR_NO_MATCH -> "Ses algılanamadı, tekrar deneyin."
        SpeechRecognizer.ERROR_SPEECH_TIMEOUT -> "Ses bekleme süresi doldu."
        SpeechRecognizer.ERROR_INSUFFICIENT_PERMISSIONS -> "Mikrofon izni eksik."
        else -> "Konuşma tanıma kesildi ($code)."
    }

    fun dispose() {
        mainHandler.post {
            try {
                speechRecognizer?.destroy()
            } catch (_: Exception) {}
            speechRecognizer = null
            eventSink = null
        }
    }
}
