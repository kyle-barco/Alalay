package com.alalayai.alalay

import android.app.NotificationManager
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import android.speech.RecognitionSupport
import android.speech.RecognitionSupportCallback
import android.speech.RecognizerIntent
import android.speech.SpeechRecognizer
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * Hosts Flutter and a small "system" channel for checks that no plugin
 * exposes. Used by lib/services/permission_service.dart and
 * lib/services/speech_service.dart.
 *
 * A FragmentActivity because local_auth (fingerprint lock on shared phones)
 * needs one.
 */
class MainActivity : FlutterFragmentActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "canUseFullScreenIntent" -> result.success(canUseFullScreenIntent())
                    "openFullScreenIntentSettings" -> {
                        openFullScreenIntentSettings()
                        result.success(null)
                    }
                    "checkSpeechSupport" -> checkSpeechSupport(result)
                    else -> result.notImplemented()
                }
            }
    }

    /** Android 14+ may revoke full-screen alerts; older versions always allow them. */
    private fun canUseFullScreenIntent(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.UPSIDE_DOWN_CAKE) return true
        val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        return manager.canUseFullScreenIntent()
    }

    private fun openFullScreenIntentSettings() {
        val intent = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            Intent(Settings.ACTION_MANAGE_APP_USE_FULL_SCREEN_INTENT)
                .setData(Uri.parse("package:$packageName"))
        } else {
            Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS)
                .setData(Uri.parse("package:$packageName"))
        }
        startActivity(intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
    }

    /**
     * Queries Android's SpeechRecognizer for both online and on-device
     * language support (API 33+). Unlike speech_to_text.locales(), which only
     * inspects supportedOnDeviceLanguages, this returns onlineLanguages,
     * installedOnDeviceLanguages, and supportedOnDeviceLanguages.
     */
    private fun checkSpeechSupport(result: MethodChannel.Result) {
        val recognitionAvailable = SpeechRecognizer.isRecognitionAvailable(this)
        val onDeviceAvailable = Build.VERSION.SDK_INT >= Build.VERSION_CODES.S &&
            SpeechRecognizer.isOnDeviceRecognitionAvailable(this)

        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) {
            result.success(
                mapOf(
                    "recognitionAvailable" to recognitionAvailable,
                    "onDeviceAvailable" to onDeviceAvailable,
                    "checkedSupport" to false,
                    "onlineLanguages" to emptyList<String>(),
                    "installedOnDeviceLanguages" to emptyList<String>(),
                    "supportedOnDeviceLanguages" to emptyList<String>(),
                )
            )
            return
        }

        val online = linkedSetOf<String>()
        val installed = linkedSetOf<String>()
        val supportedOnDevice = linkedSetOf<String>()
        var anySucceeded = false
        var lastError: String? = null
        var finished = false
        val recognizers = mutableListOf<SpeechRecognizer>()
        val mainHandler = Handler(Looper.getMainLooper())

        fun complete() {
            if (finished) return
            finished = true
            mainHandler.removeCallbacksAndMessages(null)
            for (r in recognizers) {
                try {
                    r.destroy()
                } catch (_: Exception) {
                }
            }
            recognizers.clear()
            result.success(
                mapOf(
                    "recognitionAvailable" to recognitionAvailable,
                    "onDeviceAvailable" to onDeviceAvailable,
                    "checkedSupport" to anySucceeded,
                    "onlineLanguages" to online.toList(),
                    "installedOnDeviceLanguages" to installed.toList(),
                    "supportedOnDeviceLanguages" to supportedOnDevice.toList(),
                    "error" to lastError,
                )
            )
        }

        val pending = mutableListOf<() -> SpeechRecognizer>()
        if (recognitionAvailable) {
            pending.add { SpeechRecognizer.createSpeechRecognizer(this) }
        }
        if (onDeviceAvailable) {
            pending.add { SpeechRecognizer.createOnDeviceSpeechRecognizer(this) }
        }
        if (pending.isEmpty()) {
            complete()
            return
        }

        var remaining = pending.size
        val executor = ContextCompat.getMainExecutor(this)
        val intent = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH)

        mainHandler.postDelayed({ complete() }, SPEECH_SUPPORT_TIMEOUT_MS)

        for (factory in pending) {
            try {
                val recognizer = factory()
                recognizers.add(recognizer)
                recognizer.checkRecognitionSupport(
                    intent,
                    executor,
                    object : RecognitionSupportCallback {
                        override fun onSupportResult(recognitionSupport: RecognitionSupport) {
                            anySucceeded = true
                            online.addAll(recognitionSupport.onlineLanguages)
                            installed.addAll(recognitionSupport.installedOnDeviceLanguages)
                            supportedOnDevice.addAll(recognitionSupport.supportedOnDeviceLanguages)
                            remaining--
                            if (remaining <= 0) complete()
                        }

                        override fun onError(error: Int) {
                            lastError = "recognition_support_error_$error"
                            remaining--
                            if (remaining <= 0) complete()
                        }
                    }
                )
            } catch (e: Exception) {
                lastError = e.message ?: e.javaClass.simpleName
                remaining--
                if (remaining <= 0) complete()
            }
        }
    }

    companion object {
        private const val CHANNEL = "com.alalayai.alalay/system"
        private const val SPEECH_SUPPORT_TIMEOUT_MS = 4000L
    }
}
