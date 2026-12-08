package com.projetoleitor.projeto_leitor

import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
    private var focusPlugin: FocusDndPlugin? = null
    private var ttsPlugin: TtsPlaybackPlugin? = null
    private var secureTokenPlugin: SecureTokenPlugin? = null
    private var wakeWordPlugin: WakeWordPlugin? = null
    private var oauthBrowserPlugin: OAuthBrowserPlugin? = null
    private var networkStatusPlugin: NetworkStatusPlugin? = null
    private var ocrPlugin: OcrPlugin? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        focusPlugin = FocusDndPlugin(applicationContext, messenger)
        ttsPlugin = TtsPlaybackPlugin(applicationContext, messenger)
        secureTokenPlugin = SecureTokenPlugin(applicationContext, messenger)
        wakeWordPlugin = WakeWordPlugin(this, messenger)
        oauthBrowserPlugin = OAuthBrowserPlugin(this, messenger)
        networkStatusPlugin = NetworkStatusPlugin(applicationContext, messenger)
        ocrPlugin = OcrPlugin(messenger)
    }

    override fun onNewIntent(intent: Intent) {
        setIntent(intent)
        oauthBrowserPlugin?.onNewIntent(intent)
        super.onNewIntent(intent)
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        if (wakeWordPlugin?.onRequestPermissionsResult(requestCode, permissions, grantResults) == true) {
            return
        }
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
    }

    override fun onResume() {
        super.onResume()
        wakeWordPlugin?.onHostResumed()
        oauthBrowserPlugin?.onHostResumed()
    }

    override fun onPause() {
        wakeWordPlugin?.onHostPaused()
        super.onPause()
    }

    override fun onStop() {
        wakeWordPlugin?.onHostBackgrounded()
        super.onStop()
    }

    override fun onDestroy() {
        wakeWordPlugin?.dispose()
        wakeWordPlugin = null
        oauthBrowserPlugin?.dispose()
        oauthBrowserPlugin = null
        networkStatusPlugin?.dispose()
        networkStatusPlugin = null
        ocrPlugin?.dispose()
        ocrPlugin = null
        super.onDestroy()
    }
}
