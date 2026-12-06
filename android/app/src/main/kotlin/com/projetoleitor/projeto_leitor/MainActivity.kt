package com.projetoleitor.projeto_leitor

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
    private var focusPlugin: FocusDndPlugin? = null
    private var ttsPlugin: TtsPlaybackPlugin? = null
    private var secureTokenPlugin: SecureTokenPlugin? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        focusPlugin = FocusDndPlugin(applicationContext, messenger)
        ttsPlugin = TtsPlaybackPlugin(applicationContext, messenger)
        secureTokenPlugin = SecureTokenPlugin(applicationContext, messenger)
    }
}
