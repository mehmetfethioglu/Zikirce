package com.akarworks.organicscore

import android.Manifest
import android.app.Activity
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.speech.RecognizerIntent
import androidx.core.app.ActivityCompat
import androidx.core.app.NotificationManagerCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        private const val METHOD_CHANNEL_NAME = "com.akarworks.kilerce/notifications"
        private const val VOICE_CHANNEL_NAME = "com.akarworks.kilerce/voice"
        private const val EXPIRY_NOTIFICATION_ID = 32216
        private const val REQ_POST_NOTIFICATIONS = 9104
        private const val REQ_VOICE_RECOGNITION = 9105
    }

    private var pendingPermissionResult: MethodChannel.Result? = null
    private var pendingVoiceResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, METHOD_CHANNEL_NAME)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "requestNotificationPermission" -> {
                        handlePermissionRequest(result)
                    }
                    "areNotificationsEnabled" -> {
                        result.success(KilerceNotificationHelper.hasNotificationPermission(this))
                    }
                    "showNotification" -> {
                        val id = call.argument<Number>("id")?.toInt() ?: 32220
                        val channelId = call.argument<String>("channelId")
                            ?: KilerceNotificationHelper.CHANNEL_MENU
                        val title = call.argument<String>("title") ?: "Kilerce"
                        val body = call.argument<String>("body") ?: ""
                        result.success(
                            KilerceNotificationHelper.showNotification(
                                this,
                                id,
                                channelId,
                                title,
                                body
                            )
                        )
                    }
                    "showExpiryNotification" -> {
                        val title = call.argument<String>("title") ?: "Kilerce Tazelik Hatırlatıcısı"
                        val body = call.argument<String>("body")
                            ?: "Dolabında tazeyken değerlendirebileceğin lezzetler var."
                        val shown = KilerceNotificationHelper.showNotification(
                            this,
                            EXPIRY_NOTIFICATION_ID,
                            KilerceNotificationHelper.CHANNEL_SKT,
                            title,
                            body
                        )
                        result.success(shown)
                    }
                    "scheduleReminder" -> {
                        val id = call.argument<Number>("id")?.toInt() ?: 32220
                        val channelId = call.argument<String>("channelId")
                            ?: KilerceNotificationHelper.CHANNEL_MENU
                        val title = call.argument<String>("title") ?: "Kilerce"
                        val body = call.argument<String>("body") ?: ""
                        val triggerAtMillis = call.argument<Number>("triggerAtMillis")?.toLong() ?: 0L
                        val scheduled = KilerceNotificationHelper.scheduleReminder(
                            this,
                            id,
                            channelId,
                            title,
                            body,
                            triggerAtMillis
                        )
                        result.success(scheduled)
                    }
                    "cancelReminder" -> {
                        val id = call.argument<Number>("id")?.toInt() ?: 32220
                        KilerceNotificationHelper.cancelReminder(this, id)
                        result.success(true)
                    }
                    "openEmailClient" -> {
                        val to = call.argument<String>("to") ?: ""
                        val subject = call.argument<String>("subject") ?: ""
                        val body = call.argument<String>("body") ?: ""
                        result.success(launchEmailClient(to, subject, body))
                    }
                    else -> result.notImplemented()
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, VOICE_CHANNEL_NAME)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "isVoiceAvailable" -> {
                        val intent = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH)
                        val available = packageManager.queryIntentActivities(intent, 0).isNotEmpty()
                        result.success(available)
                    }
                    "listenTurkish" -> {
                        val prompt = call.argument<String>("prompt")
                            ?: "Aldıklarını söyle: örn. 2 kg domates, yarım kilo kıyma"
                        handleListenTurkish(prompt, result)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun handlePermissionRequest(result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) {
            result.success(NotificationManagerCompat.from(this).areNotificationsEnabled())
            return
        }
        val alreadyGranted = ContextCompat.checkSelfPermission(
            this,
            Manifest.permission.POST_NOTIFICATIONS
        ) == PackageManager.PERMISSION_GRANTED
        if (alreadyGranted) {
            result.success(true)
            return
        }
        if (pendingPermissionResult != null) {
            result.success(false)
            return
        }
        pendingPermissionResult = result
        ActivityCompat.requestPermissions(
            this,
            arrayOf(Manifest.permission.POST_NOTIFICATIONS),
            REQ_POST_NOTIFICATIONS
        )
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == REQ_POST_NOTIFICATIONS) {
            val granted = grantResults.isNotEmpty() &&
                grantResults[0] == PackageManager.PERMISSION_GRANTED
            pendingPermissionResult?.success(granted)
            pendingPermissionResult = null
        }
    }

    private fun handleListenTurkish(prompt: String, result: MethodChannel.Result) {
        if (pendingVoiceResult != null) {
            result.success(null)
            return
        }
        val intent = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH).apply {
            putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL, RecognizerIntent.LANGUAGE_MODEL_FREE_FORM)
            putExtra(RecognizerIntent.EXTRA_LANGUAGE, "tr-TR")
            putExtra(RecognizerIntent.EXTRA_LANGUAGE_PREFERENCE, "tr-TR")
            putExtra(RecognizerIntent.EXTRA_PROMPT, prompt)
        }
        val canHandle = packageManager.queryIntentActivities(intent, 0).isNotEmpty()
        if (!canHandle) {
            result.success(null)
            return
        }
        pendingVoiceResult = result
        try {
            @Suppress("DEPRECATION")
            startActivityForResult(intent, REQ_VOICE_RECOGNITION)
        } catch (_: Exception) {
            pendingVoiceResult = null
            result.success(null)
        }
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == REQ_VOICE_RECOGNITION) {
            val transcript = if (resultCode == Activity.RESULT_OK) {
                data?.getStringArrayListExtra(RecognizerIntent.EXTRA_RESULTS)?.firstOrNull()?.trim()
            } else {
                null
            }
            pendingVoiceResult?.success(transcript)
            pendingVoiceResult = null
        }
    }

    private fun launchEmailClient(to: String, subject: String, body: String): Boolean {
        return try {
            val mailtoUri = Uri.parse(
                "mailto:${Uri.encode(to)}?subject=${Uri.encode(subject)}&body=${Uri.encode(body)}"
            )
            val intent = Intent(Intent.ACTION_SENDTO, mailtoUri)
            startActivity(intent)
            true
        } catch (_: Exception) {
            false
        }
    }
}
