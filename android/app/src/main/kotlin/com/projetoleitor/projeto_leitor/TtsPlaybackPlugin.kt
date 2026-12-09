package com.projetoleitor.projeto_leitor

import android.content.Context
import android.media.AudioAttributes
import android.media.AudioFocusRequest
import android.media.AudioManager
import android.media.MediaMetadata
import android.media.MediaPlayer
import android.media.session.MediaSession
import android.media.session.PlaybackState
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.speech.tts.TextToSpeech
import android.speech.tts.UtteranceProgressListener
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.Locale

/**
 * TTS / cached-audio playback bridge (channel `projeto_leitor/tts`).
 *
 * - `speak`: Android [TextToSpeech] (offline fallback voice).
 * - `playFile`: [MediaPlayer] for cached cloned-voice audio.
 * - [MediaSession] exposes lock-screen / headset controls; [TtsPlaybackService]
 *   keeps playback alive in the background as a media-playback foreground service.
 */
class TtsPlaybackPlugin(
    private val context: Context,
    messenger: BinaryMessenger,
) : MethodChannel.MethodCallHandler, TextToSpeech.OnInitListener {

    companion object {
        const val CHANNEL = "projeto_leitor/tts"

        @Volatile
        var sessionToken: MediaSession.Token? = null
    }

    private val channel = MethodChannel(messenger, CHANNEL).also {
        it.setMethodCallHandler(this)
    }
    private val mainHandler = Handler(Looper.getMainLooper())
    private val audioManager by lazy {
        context.getSystemService(Context.AUDIO_SERVICE) as AudioManager
    }

    private var tts: TextToSpeech? = null
    private var ttsReady = false
    private var pendingSpeak: (() -> Unit)? = null
    private var player: MediaPlayer? = null
    private var focusRequest: AudioFocusRequest? = null
    private var session: MediaSession? = null

    private fun ensureSession(): MediaSession? {
        session?.let { return it }
        return try {
            MediaSession(context, "ProjetoLeitorTts").apply {
                setCallback(object : MediaSession.Callback() {
                    override fun onPlay() = sendRemote("play")
                    override fun onPause() = sendRemote("pause")
                    override fun onSkipToNext() = sendRemote("next")
                    override fun onSkipToPrevious() = sendRemote("previous")
                    override fun onStop() = sendRemote("stop")
                })
                isActive = true
            }.also { created ->
                session = created
                sessionToken = created.sessionToken
            }
        } catch (_: Throwable) {
            null
        }
    }

    private fun sendRemote(command: String) {
        mainHandler.post { channel.invokeMethod("remoteCommand", mapOf("command" to command)) }
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "speak" -> {
                val id = call.argument<Int>("id") ?: 0
                val text = call.argument<String>("text") ?: ""
                val rate = (call.argument<Double>("rate") ?: 1.0).toFloat()
                val language = call.argument<String>("language")
                speak(id, text, rate, language)
                result.success(null)
            }

            "stopSpeaking" -> {
                tts?.stop()
                abandonFocus()
                result.success(null)
            }

            "playFile" -> {
                val id = call.argument<Int>("id") ?: 0
                val path = call.argument<String>("path") ?: ""
                try {
                    playFile(id, path)
                    result.success(null)
                } catch (e: Exception) {
                    result.error("play_failed", e.message, null)
                }
            }

            "pauseFile" -> {
                player?.takeIf { it.isPlaying }?.pause()
                result.success(null)
            }

            "resumeFile" -> {
                player?.takeIf { !it.isPlaying }?.start()
                result.success(null)
            }

            "stopFile" -> {
                releasePlayer()
                abandonFocus()
                result.success(null)
            }

            "setNowPlaying" -> {
                val title = call.argument<String>("title") ?: ""
                val subtitle = call.argument<String>("subtitle") ?: ""
                val playing = call.argument<Boolean>("playing") ?: false
                updateSession(title, subtitle, playing)
                result.success(null)
            }

            else -> result.notImplemented()
        }
    }

    private fun speak(id: Int, text: String, rate: Float, language: String?) {
        runCatching { ensureSession() }
        val run: () -> Unit = {
            val engine = tts!!
            engine.setSpeechRate(rate)
            val targetLocale = if (!language.isNullOrBlank()) {
                Locale.forLanguageTag(language.trim())
            } else {
                Locale("pt", "BR")
            }
            if (engine.isLanguageAvailable(targetLocale) >= TextToSpeech.LANG_AVAILABLE) {
                engine.language = targetLocale
            }
            requestFocus()
            engine.speak(text, TextToSpeech.QUEUE_FLUSH, null, id.toString())
        }
        if (tts == null) {
            pendingSpeak = run
            tts = TextToSpeech(context, this).also { engine ->
                engine.setOnUtteranceProgressListener(object : UtteranceProgressListener() {
                    override fun onStart(utteranceId: String?) {}

                    override fun onDone(utteranceId: String?) {
                        notifyDone(utteranceId)
                    }

                    @Deprecated("Deprecated in Java")
                    override fun onError(utteranceId: String?) {
                        notifyError(utteranceId, "Erro no mecanismo de TTS")
                    }

                    override fun onError(utteranceId: String?, errorCode: Int) {
                        notifyError(utteranceId, "Erro no mecanismo de TTS ($errorCode)")
                    }
                })
            }
        } else if (!ttsReady) {
            pendingSpeak = run
        } else {
            run()
        }
    }

    override fun onInit(status: Int) {
        ttsReady = status == TextToSpeech.SUCCESS
        val pending = pendingSpeak
        pendingSpeak = null
        if (ttsReady) pending?.invoke()
    }

    private fun notifyDone(utteranceId: String?) {
        val id = utteranceId?.toIntOrNull() ?: return
        mainHandler.post { channel.invokeMethod("onDone", mapOf("id" to id)) }
    }

    private fun notifyError(utteranceId: String?, message: String) {
        val id = utteranceId?.toIntOrNull() ?: return
        mainHandler.post {
            channel.invokeMethod("onError", mapOf("id" to id, "message" to message))
        }
    }

    private fun playFile(id: Int, path: String) {
        runCatching { ensureSession() }
        releasePlayer()
        requestFocus()
        val mp = MediaPlayer()
        mp.setAudioAttributes(
            AudioAttributes.Builder()
                .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
                .setUsage(AudioAttributes.USAGE_MEDIA)
                .build(),
        )
        mp.setDataSource(path)
        mp.setOnCompletionListener {
            notifyDone(id.toString())
        }
        mp.setOnErrorListener { _, what, extra ->
            notifyError(id.toString(), "MediaPlayer erro $what/$extra")
            true
        }
        mp.prepare()
        mp.start()
        player = mp
    }

    private fun releasePlayer() {
        player?.let {
            try {
                it.setOnCompletionListener(null)
                it.stop()
            } catch (_: IllegalStateException) {
            }
            it.release()
        }
        player = null
    }

    private fun requestFocus() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            if (focusRequest == null) {
                focusRequest = AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN)
                    .setAudioAttributes(
                        AudioAttributes.Builder()
                            .setUsage(AudioAttributes.USAGE_MEDIA)
                            .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
                            .build(),
                    )
                    .setOnAudioFocusChangeListener { change ->
                        if (change == AudioManager.AUDIOFOCUS_LOSS ||
                            change == AudioManager.AUDIOFOCUS_LOSS_TRANSIENT
                        ) {
                            sendRemote("pause")
                        }
                    }
                    .build()
            }
            audioManager.requestAudioFocus(focusRequest!!)
        }
    }

    private fun abandonFocus() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            focusRequest?.let { audioManager.abandonAudioFocusRequest(it) }
        }
    }

    private fun updateSession(title: String, subtitle: String, playing: Boolean) {
        val activeSession = ensureSession()
        if (activeSession != null) {
            runCatching {
                activeSession.setMetadata(
                    MediaMetadata.Builder()
                        .putString(MediaMetadata.METADATA_KEY_TITLE, title)
                        .putString(MediaMetadata.METADATA_KEY_ARTIST, subtitle)
                        .build(),
                )
                val actions = PlaybackState.ACTION_PLAY or PlaybackState.ACTION_PAUSE or
                    PlaybackState.ACTION_PLAY_PAUSE or PlaybackState.ACTION_SKIP_TO_NEXT or
                    PlaybackState.ACTION_SKIP_TO_PREVIOUS or PlaybackState.ACTION_STOP
                activeSession.setPlaybackState(
                    PlaybackState.Builder()
                        .setActions(actions)
                        .setState(
                            if (playing) PlaybackState.STATE_PLAYING else PlaybackState.STATE_PAUSED,
                            PlaybackState.PLAYBACK_POSITION_UNKNOWN,
                            1.0f,
                        )
                        .build(),
                )
            }
        }
        runCatching { TtsPlaybackService.sync(context, title, subtitle, playing) }
    }

    fun dispose() {
        channel.setMethodCallHandler(null)
        mainHandler.removeCallbacksAndMessages(null)
        pendingSpeak = null
        ttsReady = false
        runCatching {
            tts?.stop()
            tts?.shutdown()
        }
        tts = null
        releasePlayer()
        runCatching { abandonFocus() }
        runCatching {
            session?.isActive = false
            session?.release()
        }
        session = null
        sessionToken = null
    }
}
