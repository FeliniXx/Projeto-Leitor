package com.projetoleitor.projeto_leitor

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.Uri
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * Native OAuth 2.0 PKCE browser launcher (`projeto_leitor/oauth`).
 *
 * Opens the system browser / Chrome Custom Tab for interactive authorization
 * and resolves the pending MethodChannel call when `MainActivity.onNewIntent`
 * receives the custom-scheme redirect URI.
 */
class OAuthBrowserPlugin(
    private val activity: Activity,
    messenger: BinaryMessenger,
) : MethodChannel.MethodCallHandler {

    companion object {
        const val CHANNEL = "projeto_leitor/oauth"
        private const val EXTRA_CUSTOM_TABS_SESSION = "android.support.customtabs.extra.SESSION"
        private const val CANCEL_DEBOUNCE_MS = 350L
    }

    private val mainHandler = Handler(Looper.getMainLooper())
    private val channel = MethodChannel(messenger, CHANNEL).also {
        it.setMethodCallHandler(this)
    }

    private var pendingResult: MethodChannel.Result? = null
    private var expectedScheme: String? = null
    private var awaitingCallback = false
    private var isDisposed = false
    private var cancelRunnable: Runnable? = null

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "authorize" -> {
                val url = call.argument<String>("url")?.trim().orEmpty()
                val callbackScheme = call.argument<String>("callbackScheme")?.trim().orEmpty()
                if (!url.startsWith("https://") || callbackScheme.isEmpty()) {
                    result.error(
                        "invalid_args",
                        "Parâmetros OAuth inválidos (URL HTTPS e callbackScheme obrigatórios).",
                        null,
                    )
                    return
                }
                launchAuthorize(url, callbackScheme, result)
            }

            else -> result.notImplemented()
        }
    }

    private fun launchAuthorize(
        url: String,
        callbackScheme: String,
        result: MethodChannel.Result,
    ) {
        mainHandler.post {
            if (isDisposed) {
                result.error("cancelled", "Atividade encerrada.", null)
                return@post
            }

            clearPendingCancellation()
            pendingResult?.error("cancelled", "Fluxo OAuth substituído por nova tentativa.", null)
            pendingResult = result
            expectedScheme = callbackScheme
            awaitingCallback = true

            val intent = Intent(Intent.ACTION_VIEW, Uri.parse(url)).apply {
                addCategory(Intent.CATEGORY_BROWSABLE)
                putExtras(Bundle().apply {
                    putBinder(EXTRA_CUSTOM_TABS_SESSION, null)
                })
                addFlags(Intent.FLAG_ACTIVITY_NO_HISTORY)
            }

            try {
                activity.startActivity(intent)
            } catch (_: ActivityNotFoundException) {
                awaitingCallback = false
                expectedScheme = null
                val failed = pendingResult
                pendingResult = null
                failed?.error(
                    "no_browser",
                    "Nenhum navegador compatível encontrado para concluir o login.",
                    null,
                )
            } catch (e: Exception) {
                awaitingCallback = false
                expectedScheme = null
                val failed = pendingResult
                pendingResult = null
                failed?.error(
                    "launch_failed",
                    e.message ?: "Não foi possível abrir o navegador para login.",
                    null,
                )
            }
        }
    }

    fun onNewIntent(intent: Intent?): Boolean {
        val data = intent?.data ?: return false
        val scheme = expectedScheme
        if (!awaitingCallback || scheme == null || data.scheme != scheme) {
            return false
        }
        clearPendingCancellation()
        awaitingCallback = false
        expectedScheme = null
        val callback = pendingResult
        pendingResult = null
        callback?.success(data.toString())
        return true
    }

    fun onHostResumed() {
        mainHandler.post {
            if (!awaitingCallback || isDisposed) return@post
            clearPendingCancellation()
            val runnable = Runnable {
                cancelRunnable = null
                if (!awaitingCallback || isDisposed) return@Runnable
                awaitingCallback = false
                expectedScheme = null
                val cancelled = pendingResult
                pendingResult = null
                cancelled?.error("cancelled", "Autenticação cancelada pelo usuário.", null)
            }
            cancelRunnable = runnable
            mainHandler.postDelayed(runnable, CANCEL_DEBOUNCE_MS)
        }
    }

    fun dispose() {
        isDisposed = true
        awaitingCallback = false
        expectedScheme = null
        clearPendingCancellation()
        pendingResult?.error("cancelled", "Sessão OAuth encerrada.", null)
        pendingResult = null
        mainHandler.removeCallbacksAndMessages(null)
        channel.setMethodCallHandler(null)
    }

    private fun clearPendingCancellation() {
        cancelRunnable?.let { mainHandler.removeCallbacks(it) }
        cancelRunnable = null
    }
}
