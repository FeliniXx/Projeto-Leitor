package com.projetoleitor.projeto_leitor

import android.Manifest
import android.app.Activity
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import android.speech.RecognitionListener
import android.speech.RecognizerIntent
import android.speech.SpeechRecognizer
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * Foreground-only offline wake-word bridge (channel `projeto_leitor/wake_word`).
 *
 * - Never requests `RECORD_AUDIO` on cold start; runtime permission is requested
 *   only when `startWakeWordCapture(requestPermission = true)` is invoked.
 * - Prefers [SpeechRecognizer.createOnDeviceSpeechRecognizer] on Android 12+ (API 31+)
 *   and falls back to [SpeechRecognizer.createSpeechRecognizer] with
 *   [RecognizerIntent.EXTRA_PREFER_OFFLINE] = true.
 * - Immediately tears down the recognizer and releases the microphone when
 *   stopped from Dart or when the host Activity moves to background.
 */
class WakeWordPlugin(
    private val activity: Activity,
    messenger: BinaryMessenger,
) : MethodChannel.MethodCallHandler {

    companion object {
        const val CHANNEL = "projeto_leitor/wake_word"
        const val REQUEST_CODE_RECORD_AUDIO = 4107
        private const val DEFAULT_LANGUAGE = "pt-BR"
        private const val MAX_CONSECUTIVE_ERRORS = 3
    }

    private val appContext: Context = activity.applicationContext
    private val mainHandler = Handler(Looper.getMainLooper())
    private val channel = MethodChannel(messenger, CHANNEL).also {
        it.setMethodCallHandler(this)
    }

    private var speechRecognizer: SpeechRecognizer? = null
    private var isCapturing = false
    private var isBackgrounded = false
    private var isDisposed = false
    private var awaitingPermissionResult = false
    private var activeLanguage = DEFAULT_LANGUAGE
    private var consecutiveErrors = 0
    private var pendingStartResult: MethodChannel.Result? = null
    private var restartRunnable: Runnable? = null

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "startWakeWordCapture" -> {
                val requestPermission = call.argument<Boolean>("requestPermission") ?: true
                val language = call.argument<String>("language")?.trim()
                if (!language.isNullOrEmpty()) {
                    activeLanguage = language
                }
                handleStartCapture(requestPermission, result)
            }

            "stopWakeWordCapture" -> {
                mainHandler.post {
                    pendingStartResult?.success(false)
                    pendingStartResult = null
                    awaitingPermissionResult = false
                    stopInternal()
                    result.success(null)
                }
            }

            "openAppSettings" -> {
                val opened = openApplicationSettings()
                result.success(opened)
            }

            else -> result.notImplemented()
        }
    }

    private fun handleStartCapture(requestPermission: Boolean, result: MethodChannel.Result) {
        mainHandler.post {
            if (isDisposed || isBackgrounded) {
                result.success(false)
                return@post
            }

            if (!isOfflineOrStandardRecognizerAvailable()) {
                result.success(false)
                return@post
            }

            if (hasRecordAudioPermission()) {
                val started = startCaptureInternal()
                result.success(started)
                return@post
            }

            if (!requestPermission) {
                result.error(
                    "permission_denied",
                    "Permissão de microfone (RECORD_AUDIO) não concedida.",
                    null,
                )
                return@post
            }

            // Replace any stale pending request safely before prompting.
            pendingStartResult?.success(false)
            pendingStartResult = result
            awaitingPermissionResult = true
            activity.requestPermissions(
                arrayOf(Manifest.permission.RECORD_AUDIO),
                REQUEST_CODE_RECORD_AUDIO,
            )
        }
    }

    fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ): Boolean {
        if (requestCode != REQUEST_CODE_RECORD_AUDIO) {
            return false
        }
        awaitingPermissionResult = false
        val pending = pendingStartResult
        pendingStartResult = null

        val granted = grantResults.isNotEmpty() &&
            grantResults[0] == PackageManager.PERMISSION_GRANTED

        if (!granted) {
            stopInternal()
            pending?.error(
                "permission_denied",
                "Permissão RECORD_AUDIO negada pelo usuário.",
                null,
            )
            return true
        }

        if (isDisposed || isBackgrounded) {
            pending?.success(false)
            return true
        }

        val started = startCaptureInternal()
        pending?.success(started)
        return true
    }

    fun onHostPaused() {
        mainHandler.post {
            // Do not cancel while Android is showing the runtime RECORD_AUDIO dialog.
            if (awaitingPermissionResult) return@post
            isBackgrounded = true
            val wasCapturing = isCapturing
            stopInternal()
            if (wasCapturing) {
                notifyCaptureStopped("background")
            }
        }
    }

    fun onHostBackgrounded() {
        mainHandler.post {
            if (awaitingPermissionResult) return@post
            isBackgrounded = true
            val wasCapturing = isCapturing
            stopInternal()
            if (wasCapturing) {
                notifyCaptureStopped("background")
            }
        }
    }

    fun onHostResumed() {
        mainHandler.post {
            isBackgrounded = false
        }
    }

    fun dispose() {
        isDisposed = true
        awaitingPermissionResult = false
        pendingStartResult?.success(false)
        pendingStartResult = null
        mainHandler.removeCallbacksAndMessages(null)
        destroyRecognizer()
        isCapturing = false
        channel.setMethodCallHandler(null)
    }

    private fun hasRecordAudioPermission(): Boolean {
        return appContext.checkSelfPermission(Manifest.permission.RECORD_AUDIO) ==
            PackageManager.PERMISSION_GRANTED
    }

    private fun isOfflineOrStandardRecognizerAvailable(): Boolean {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S &&
            SpeechRecognizer.isOnDeviceRecognitionAvailable(appContext)
        ) {
            return true
        }
        return SpeechRecognizer.isRecognitionAvailable(appContext)
    }

    private fun createRecognizer(): SpeechRecognizer? {
        return try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S &&
                SpeechRecognizer.isOnDeviceRecognitionAvailable(appContext)
            ) {
                SpeechRecognizer.createOnDeviceSpeechRecognizer(appContext)
            } else if (SpeechRecognizer.isRecognitionAvailable(appContext)) {
                SpeechRecognizer.createSpeechRecognizer(appContext)
            } else {
                null
            }
        } catch (_: Exception) {
            null
        }
    }

    private fun startCaptureInternal(): Boolean {
        if (isDisposed || isBackgrounded || !hasRecordAudioPermission()) {
            return false
        }

        cancelPendingRestart()
        consecutiveErrors = 0

        if (speechRecognizer == null) {
            val recognizer = createRecognizer() ?: return false
            recognizer.setRecognitionListener(createListener())
            speechRecognizer = recognizer
        }

        isCapturing = true
        return beginRecognitionCycle()
    }

    private fun beginRecognitionCycle(): Boolean {
        val recognizer = speechRecognizer ?: return false
        if (!isCapturing || isBackgrounded || isDisposed || !hasRecordAudioPermission()) {
            return false
        }

        val intent = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH).apply {
            putExtra(
                RecognizerIntent.EXTRA_LANGUAGE_MODEL,
                RecognizerIntent.LANGUAGE_MODEL_FREE_FORM,
            )
            putExtra(RecognizerIntent.EXTRA_LANGUAGE, activeLanguage)
            putExtra(RecognizerIntent.EXTRA_PARTIAL_RESULTS, true)
            putExtra(RecognizerIntent.EXTRA_PREFER_OFFLINE, true)
            putExtra(RecognizerIntent.EXTRA_CALLING_PACKAGE, appContext.packageName)
            putExtra(RecognizerIntent.EXTRA_MAX_RESULTS, 3)
        }

        return try {
            recognizer.startListening(intent)
            true
        } catch (_: Exception) {
            stopInternal()
            false
        }
    }

    private fun stopInternal() {
        isCapturing = false
        consecutiveErrors = 0
        cancelPendingRestart()
        destroyRecognizer()
    }

    private fun destroyRecognizer() {
        val recognizer = speechRecognizer ?: return
        speechRecognizer = null
        try {
            recognizer.cancel()
        } catch (_: Exception) {
        }
        try {
            recognizer.destroy()
        } catch (_: Exception) {
        }
    }

    private fun cancelPendingRestart() {
        restartRunnable?.let { mainHandler.removeCallbacks(it) }
        restartRunnable = null
    }

    private fun scheduleRestart(delayMs: Long) {
        cancelPendingRestart()
        if (!isCapturing || isBackgrounded || isDisposed) return
        val runnable = Runnable {
            restartRunnable = null
            if (!isCapturing || isBackgrounded || isDisposed) return@Runnable
            if (speechRecognizer == null) {
                val created = createRecognizer()
                if (created == null) {
                    stopInternal()
                    notifyCaptureStopped("unavailable")
                    return@Runnable
                }
                created.setRecognitionListener(createListener())
                speechRecognizer = created
            }
            if (!beginRecognitionCycle()) {
                notifyCaptureStopped("unavailable")
            }
        }
        restartRunnable = runnable
        mainHandler.postDelayed(runnable, delayMs)
    }

    private fun notifyCaptureStopped(reason: String) {
        if (isDisposed) return
        mainHandler.post {
            if (!isDisposed) {
                channel.invokeMethod("onCaptureStopped", mapOf("reason" to reason))
            }
        }
    }

    private fun openApplicationSettings(): Boolean {
        val intent = Intent(
            Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
            Uri.fromParts("package", appContext.packageName, null),
        ).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        return try {
            appContext.startActivity(intent)
            true
        } catch (_: Exception) {
            false
        }
    }

    private fun createListener(): RecognitionListener = object : RecognitionListener {
        override fun onReadyForSpeech(params: Bundle?) {}
        override fun onBeginningOfSpeech() {}
        override fun onRmsChanged(rmsdB: Float) {}
        override fun onBufferReceived(buffer: ByteArray?) {}
        override fun onEndOfSpeech() {}

        override fun onError(error: Int) {
            if (!isCapturing || isBackgrounded || isDisposed) return
            when (error) {
                SpeechRecognizer.ERROR_INSUFFICIENT_PERMISSIONS -> {
                    stopInternal()
                    notifyCaptureStopped("permission_denied")
                }

                SpeechRecognizer.ERROR_NO_MATCH,
                SpeechRecognizer.ERROR_SPEECH_TIMEOUT -> {
                    consecutiveErrors = 0
                    scheduleRestart(350L)
                }

                SpeechRecognizer.ERROR_RECOGNIZER_BUSY -> {
                    destroyRecognizer()
                    consecutiveErrors++
                    if (consecutiveErrors >= MAX_CONSECUTIVE_ERRORS) {
                        stopInternal()
                        notifyCaptureStopped("unavailable")
                    } else {
                        scheduleRestart(800L)
                    }
                }

                else -> {
                    consecutiveErrors++
                    if (consecutiveErrors >= MAX_CONSECUTIVE_ERRORS) {
                        stopInternal()
                        notifyCaptureStopped("unavailable")
                    } else {
                        destroyRecognizer()
                        scheduleRestart(500L * consecutiveErrors)
                    }
                }
            }
        }

        override fun onResults(results: Bundle?) {
            if (!isCapturing || isBackgrounded || isDisposed) return
            consecutiveErrors = 0
            val matches = results?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)
            val best = matches?.firstOrNull()?.trim().orEmpty()
            if (best.isNotEmpty()) {
                channel.invokeMethod("onTranscript", best)
            }
            scheduleRestart(250L)
        }

        override fun onPartialResults(partialResults: Bundle?) {
            // Full utterance matches are forwarded in onResults so trailing commands
            // after "Hey, Curador!" are never truncated mid-sentence.
        }

        override fun onEvent(eventType: Int, params: Bundle?) {}
    }
}
