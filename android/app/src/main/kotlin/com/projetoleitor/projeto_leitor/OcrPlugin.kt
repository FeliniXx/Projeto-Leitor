package com.projetoleitor.projeto_leitor

import android.graphics.BitmapFactory
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.text.TextRecognition
import com.google.mlkit.vision.text.TextRecognizer
import com.google.mlkit.vision.text.latin.TextRecognizerOptions
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * Bridge 100% offline para OCR on-device de páginas escaneadas via Google ML Kit.
 *
 * Recebe bytes PNG renderizados da página e retorna linhas reconhecidas com caixas
 * normalizadas `[0..1]` em origem top-left.
 */
class OcrPlugin(messenger: BinaryMessenger) : MethodChannel.MethodCallHandler {
    private val channel = MethodChannel(messenger, "projeto_leitor/ocr")
    private var recognizer: TextRecognizer? = null

    init {
        channel.setMethodCallHandler(this)
    }

    private fun getOrCreateRecognizer(): TextRecognizer? {
        recognizer?.let { return it }
        return try {
            TextRecognition.getClient(TextRecognizerOptions.DEFAULT_OPTIONS).also {
                recognizer = it
            }
        } catch (_: Throwable) {
            null
        }
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        if (call.method != "recognizeText") {
            result.notImplemented()
            return
        }

        val pngBytes = call.argument<ByteArray>("pngBytes")
        if (pngBytes == null || pngBytes.isEmpty()) {
            result.success(emptyMap<String, Any>())
            return
        }

        val bitmap = BitmapFactory.decodeByteArray(pngBytes, 0, pngBytes.size)
        if (bitmap == null || bitmap.width <= 0 || bitmap.height <= 0) {
            result.success(emptyMap<String, Any>())
            return
        }

        val ocrClient = getOrCreateRecognizer()
        if (ocrClient == null) {
            bitmap.recycle()
            result.error("OCR_UNAVAILABLE", "Reconhecimento OCR indisponível neste dispositivo.", null)
            return
        }

        val width = bitmap.width.toDouble()
        val height = bitmap.height.toDouble()
        val inputImage = InputImage.fromBitmap(bitmap, 0)

        ocrClient.process(inputImage)
            .addOnSuccessListener { visionText ->
                val lines = ArrayList<Map<String, Any>>()
                for (block in visionText.textBlocks) {
                    for (line in block.lines) {
                        val rect = line.boundingBox ?: continue
                        val trimmed = line.text.trim()
                        if (trimmed.isEmpty()) continue
                        lines.add(
                            mapOf(
                                "text" to trimmed,
                                "left" to (rect.left.toDouble() / width).coerceIn(0.0, 1.0),
                                "top" to (rect.top.toDouble() / height).coerceIn(0.0, 1.0),
                                "right" to (rect.right.toDouble() / width).coerceIn(0.0, 1.0),
                                "bottom" to (rect.bottom.toDouble() / height).coerceIn(0.0, 1.0),
                            ),
                        )
                    }
                }
                bitmap.recycle()
                result.success(
                    mapOf(
                        "text" to visionText.text,
                        "lines" to lines,
                    ),
                )
            }
            .addOnFailureListener { error ->
                bitmap.recycle()
                result.error("OCR_FAILED", error.localizedMessage ?: "Falha no OCR local", null)
            }
    }

    fun dispose() {
        channel.setMethodCallHandler(null)
        runCatching { recognizer?.close() }
        recognizer = null
    }
}
