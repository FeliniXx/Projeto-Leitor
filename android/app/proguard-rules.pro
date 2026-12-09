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

# Keep Google ML Kit Text Recognition & Common Component Registrars
-keep class com.google.mlkit.vision.text.** { *; }
-keep class com.google.mlkit.vision.common.** { *; }
-keep class com.google.mlkit.common.** { *; }
-keep class com.google.firebase.components.** { *; }
-dontwarn com.google.mlkit.**

# Keep VideoPlayer (ExoPlayer / Media3) & FilePicker & Dart JNI bridges
-keep class io.flutter.plugins.videoplayer.** { *; }
-keep class androidx.media3.** { *; }
-dontwarn androidx.media3.**
-keep class com.mr.flutter.plugin.filepicker.** { *; }
-keep class com.github.dart_lang.jni.** { *; }
-keep class com.github.dart_lang.jni_flutter.** { *; }
