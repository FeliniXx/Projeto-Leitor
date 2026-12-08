/// Shared platform MethodChannel identifiers across Android and iOS bridges.
abstract final class PlatformChannels {
  /// NotificationManager DND (Android) and Focus Filter / status (iOS).
  static const String focus = 'projeto_leitor/focus';

  /// OS TTS engine, cached audio player, and MediaSession / NowPlaying controls.
  static const String tts = 'projeto_leitor/tts';

  /// Encrypted key-value storage (Android Keystore AES-GCM / iOS Keychain).
  static const String secureStorage = 'projeto_leitor/secure_storage';

  /// Foreground 100% offline wake-word microphone stream ("Hey, Curador!").
  static const String wakeWord = 'projeto_leitor/wake_word';

  /// Native OAuth 2.0 PKCE browser launcher (Custom Tabs / ASWebAuthenticationSession).
  static const String oauth = 'projeto_leitor/oauth';

  /// Active network metered / Wi-Fi state (ConnectivityManager / NWPathMonitor).
  static const String network = 'projeto_leitor/network';

  /// Offline on-device OCR for scanned PDFs (ML Kit Android / Vision iOS).
  static const String ocr = 'projeto_leitor/ocr';
}
