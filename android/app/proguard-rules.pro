# Flutter Engine & Embedding
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.embedding.** { *; }
-dontwarn io.flutter.embedding.**

# Keep JNI native methods and app MethodChannel / foreground service bridges
-keepclasseswithmembernames class * {
    native <methods>;
}
-keep class com.projetoleitor.projeto_leitor.** { *; }

# Keep pdfrx / PDFium JNI & Dart FFI hooks
-keep class jp.espresso3389.pdfrx.** { *; }
-dontwarn jp.espresso3389.pdfrx.**

# Keep SQLite3 / Drift native bindings
-keep class org.sqlite.** { *; }
-keep class eu.simonbinder.** { *; }
-dontwarn org.sqlite.**

# Keep AndroidX Media / Notification callbacks
-keep class androidx.media.** { *; }
-keep class android.support.v4.media.** { *; }
-dontwarn com.google.errorprone.annotations.**
-dontwarn javax.annotation.**

# Keep Google ML Kit Text Recognition (on-device bundled OCR)
-keep class com.google.mlkit.vision.text.** { *; }
-keep class com.google.mlkit.vision.common.** { *; }
-dontwarn com.google.mlkit.**
