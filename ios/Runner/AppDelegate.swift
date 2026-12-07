import Flutter
import UIKit
import AVFoundation
import MediaPlayer
import AppIntents
import Security

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var ttsBridge: TtsPlaybackBridge?
  private var focusBridge: FocusStatusBridge?
  private var secureTokenBridge: SecureTokenBridge?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "ProjetoLeitorBridges") {
      let messenger = registrar.messenger()
      ttsBridge = TtsPlaybackBridge(messenger: messenger)
      focusBridge = FocusStatusBridge(messenger: messenger)
      secureTokenBridge = SecureTokenBridge(messenger: messenger)
    }
  }
}

// MARK: - TTS / cached audio (channel `projeto_leitor/tts`)

/// AVSpeechSynthesizer (offline fallback voice) + AVAudioPlayer (cached cloned-voice audio),
/// with lock-screen controls through MPRemoteCommandCenter / MPNowPlayingInfoCenter.
/// Background playback requires `UIBackgroundModes = audio` in Info.plist.
final class TtsPlaybackBridge: NSObject, AVSpeechSynthesizerDelegate, AVAudioPlayerDelegate {
  private let channel: FlutterMethodChannel
  private let synthesizer = AVSpeechSynthesizer()
  private var player: AVAudioPlayer?
  private var speakId: Int?
  private var fileId: Int?

  init(messenger: FlutterBinaryMessenger) {
    channel = FlutterMethodChannel(name: "projeto_leitor/tts", binaryMessenger: messenger)
    super.init()
    synthesizer.delegate = self
    channel.setMethodCallHandler { [weak self] call, result in
      self?.handle(call, result: result)
    }
    configureRemoteCommands()
  }

  private func activateSession() {
    let session = AVAudioSession.sharedInstance()
    try? session.setCategory(.playback, mode: .spokenAudio, options: [])
    try? session.setActive(true)
  }

  private func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    let args = call.arguments as? [String: Any] ?? [:]
    switch call.method {
    case "speak":
      guard let id = args["id"] as? Int, let text = args["text"] as? String else {
        result(FlutterError(code: "bad_args", message: "speak requires id/text", details: nil))
        return
      }
      let rate = (args["rate"] as? Double) ?? 1.0
      let rawLang = (args["language"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines)
      let langTag = (rawLang?.isEmpty == false) ? rawLang! : "pt-BR"
      activateSession()
      let utterance = AVSpeechUtterance(string: text)
      utterance.voice = AVSpeechSynthesisVoice(language: langTag) ?? AVSpeechSynthesisVoice(language: "pt-BR")
      let base = AVSpeechUtteranceDefaultSpeechRate
      utterance.rate = Float(min(max(Double(base) * rate, Double(AVSpeechUtteranceMinimumSpeechRate)),
                                 Double(AVSpeechUtteranceMaximumSpeechRate)))
      speakId = id
      synthesizer.speak(utterance)
      result(nil)

    case "stopSpeaking":
      speakId = nil  // cleared first so the cancel callback does not report completion
      synthesizer.stopSpeaking(at: .immediate)
      result(nil)

    case "playFile":
      guard let id = args["id"] as? Int, let path = args["path"] as? String else {
        result(FlutterError(code: "bad_args", message: "playFile requires id/path", details: nil))
        return
      }
      activateSession()
      do {
        let p = try AVAudioPlayer(contentsOf: URL(fileURLWithPath: path))
        p.delegate = self
        p.prepareToPlay()
        p.play()
        player = p
        fileId = id
        result(nil)
      } catch {
        result(FlutterError(code: "play_failed", message: error.localizedDescription, details: nil))
      }

    case "pauseFile":
      player?.pause()
      result(nil)

    case "resumeFile":
      player?.play()
      result(nil)

    case "stopFile":
      fileId = nil
      player?.stop()
      player = nil
      result(nil)

    case "setNowPlaying":
      let title = args["title"] as? String ?? ""
      let subtitle = args["subtitle"] as? String ?? ""
      let playing = args["playing"] as? Bool ?? false
      MPNowPlayingInfoCenter.default().nowPlayingInfo = [
        MPMediaItemPropertyTitle: title,
        MPMediaItemPropertyArtist: subtitle,
        MPNowPlayingInfoPropertyPlaybackRate: playing ? 1.0 : 0.0,
      ]
      result(nil)

    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private func configureRemoteCommands() {
    let center = MPRemoteCommandCenter.shared()
    func bind(_ command: MPRemoteCommand, _ name: String) {
      command.isEnabled = true
      command.addTarget { [weak self] _ in
        self?.channel.invokeMethod("remoteCommand", arguments: ["command": name])
        return .success
      }
    }
    bind(center.playCommand, "play")
    bind(center.pauseCommand, "pause")
    bind(center.togglePlayPauseCommand, "toggle")
    bind(center.nextTrackCommand, "next")
    bind(center.previousTrackCommand, "previous")
  }

  // MARK: AVSpeechSynthesizerDelegate
  func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
    guard let id = speakId else { return }
    speakId = nil
    channel.invokeMethod("onDone", arguments: ["id": id])
  }

  // MARK: AVAudioPlayerDelegate
  func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
    guard let id = fileId else { return }
    fileId = nil
    if flag {
      channel.invokeMethod("onDone", arguments: ["id": id])
    } else {
      channel.invokeMethod("onError", arguments: ["id": id, "message": "Falha na reprodução do áudio"])
    }
  }

  func audioPlayerDecodeErrorDidOccur(_ player: AVAudioPlayer, error: Error?) {
    guard let id = fileId else { return }
    fileId = nil
    channel.invokeMethod(
      "onError",
      arguments: ["id": id, "message": error?.localizedDescription ?? "Erro de decodificação"]
    )
  }
}

// MARK: - Focus (channel `projeto_leitor/focus`)

/// iOS gives third-party apps NO public API to toggle the system Focus / Do Not Disturb.
/// This bridge therefore reports `supportsSystemDnd = false`; the Pomodoro timer keeps
/// running, and the app reacts to the user's Focus through `ReaderFocusFilter` below.
final class FocusStatusBridge: NSObject {
  static let activeKey = "focus_filter_active"

  private let channel: FlutterMethodChannel

  init(messenger: FlutterBinaryMessenger) {
    channel = FlutterMethodChannel(name: "projeto_leitor/focus", binaryMessenger: messenger)
    super.init()
    channel.setMethodCallHandler { call, result in
      switch call.method {
      case "getStatus":
        result([
          "platform": "ios",
          "supportsSystemDnd": false,
          "permissionGranted": false,
          "pendingRestore": false,
          "focusFilterActive": UserDefaults.standard.bool(forKey: FocusStatusBridge.activeKey),
        ])
      case "openPermissionSettings":
        if let url = URL(string: UIApplication.openSettingsURLString) {
          DispatchQueue.main.async { UIApplication.shared.open(url) }
        }
        result(nil)
      case "enableDnd":
        result(["applied": false, "reason": "unsupported"])
      case "restoreDnd":
        result(["restored": false, "reason": "nothing_to_restore"])
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }
}

/// Focus Filter: lets the user attach "Projeto Leitor" to a system Focus
/// (Settings ▸ Focus ▸ Focus Filters). When that Focus turns on, iOS runs `perform()`.
@available(iOS 16.0, *)
struct ReaderFocusFilter: SetFocusFilterIntent {
  static var title: LocalizedStringResource = "Modo Leitura"
  static var description: IntentDescription? =
    IntentDescription("Silencia os avisos internos do Projeto Leitor durante este Foco.")

  @Parameter(title: "Silenciar avisos do app", default: true)
  var muteInAppNotifications: Bool

  var displayRepresentation: DisplayRepresentation {
    DisplayRepresentation(
      title: "Modo Leitura",
      subtitle: muteInAppNotifications ? "Avisos silenciados" : "Avisos ativos"
    )
  }

  func perform() async throws -> some IntentResult {
    UserDefaults.standard.set(true, forKey: FocusStatusBridge.activeKey)
    UserDefaults.standard.set(muteInAppNotifications, forKey: "focus_filter_mute")
    return .result()
  }
}

// MARK: - Keychain Secure Token Store (channel `projeto_leitor/secure_storage`)

final class SecureTokenBridge: NSObject {
  private let channel: FlutterMethodChannel
  private let service = "com.projetoleitor.oauth"

  init(messenger: FlutterBinaryMessenger) {
    channel = FlutterMethodChannel(name: "projeto_leitor/secure_storage", binaryMessenger: messenger)
    super.init()
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self else { return }
      let args = call.arguments as? [String: Any] ?? [:]
      guard let key = args["key"] as? String, !key.isEmpty else {
        result(FlutterError(code: "bad_args", message: "Missing key", details: nil))
        return
      }
      switch call.method {
      case "read":
        result(self.read(key: key))
      case "write":
        let value = args["value"] as? String ?? ""
        self.write(key: key, value: value)
        result(nil)
      case "delete":
        self.delete(key: key)
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  private func read(key: String) -> String? {
    let query: [String: Any] = [
      kSecClass as String: kSecClassGenericPassword,
      kSecAttrService as String: service,
      kSecAttrAccount as String: key,
      kSecReturnData as String: true,
      kSecMatchLimit as String: kSecMatchLimitOne,
    ]
    var item: CFTypeRef?
    guard SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess,
          let data = item as? Data else {
      return nil
    }
    return String(data: data, encoding: .utf8)
  }

  private func write(key: String, value: String) {
    let data = Data(value.utf8)
    let query: [String: Any] = [
      kSecClass as String: kSecClassGenericPassword,
      kSecAttrService as String: service,
      kSecAttrAccount as String: key,
    ]
    let attrs: [String: Any] = [
      kSecValueData as String: data,
      kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly,
    ]
    if SecItemUpdate(query as CFDictionary, attrs as CFDictionary) == errSecItemNotFound {
      var addQuery = query
      addQuery[kSecValueData as String] = data
      addQuery[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
      SecItemAdd(addQuery as CFDictionary, nil)
    }
  }

  private func delete(key: String) {
    let query: [String: Any] = [
      kSecClass as String: kSecClassGenericPassword,
      kSecAttrService as String: service,
      kSecAttrAccount as String: key,
    ]
    SecItemDelete(query as CFDictionary)
  }
}
