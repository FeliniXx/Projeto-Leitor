import Flutter
import UIKit
import AVFoundation
import MediaPlayer
import AppIntents
import Security
import Speech
import AuthenticationServices
import Network
import Vision

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var ttsBridge: TtsPlaybackBridge?
  private var focusBridge: FocusStatusBridge?
  private var secureTokenBridge: SecureTokenBridge?
  private var wakeWordBridge: WakeWordBridge?
  private var oauthBrowserBridge: OAuthBrowserBridge?
  private var networkStatusBridge: NetworkStatusBridge?
  private var ocrBridge: OcrBridge?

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
      wakeWordBridge = WakeWordBridge(messenger: messenger)
      oauthBrowserBridge = OAuthBrowserBridge(messenger: messenger)
      networkStatusBridge = NetworkStatusBridge(messenger: messenger)
      ocrBridge = OcrBridge(messenger: messenger)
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

// MARK: - Foreground Offline Wake Word (channel `projeto_leitor/wake_word`)

/// On-device `SFSpeechRecognizer` mirror of Android's `WakeWordPlugin` for
/// `"Hey, Curador!"`. Only captures audio in foreground and releases the
/// microphone immediately on stop or background transitions.
final class WakeWordBridge: NSObject {
  private let channel: FlutterMethodChannel
  private let audioEngine = AVAudioEngine()
  private var speechRecognizer: SFSpeechRecognizer?
  private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
  private var recognitionTask: SFSpeechRecognitionTask?
  private var partialFlushWorkItem: DispatchWorkItem?
  private var latestTranscript: String = ""
  private var activeLanguage: String = "pt-BR"
  private var isCapturing = false
  private var isBackgrounded = false
  private var awaitingPermissionPrompt = false

  init(messenger: FlutterBinaryMessenger) {
    channel = FlutterMethodChannel(name: "projeto_leitor/wake_word", binaryMessenger: messenger)
    super.init()
    channel.setMethodCallHandler { [weak self] call, result in
      self?.handle(call, result: result)
    }
    let center = NotificationCenter.default
    center.addObserver(
      self,
      selector: #selector(handleResignActive),
      name: UIApplication.willResignActiveNotification,
      object: nil
    )
    center.addObserver(
      self,
      selector: #selector(handleEnterBackground),
      name: UIApplication.didEnterBackgroundNotification,
      object: nil
    )
    center.addObserver(
      self,
      selector: #selector(handleBecomeActive),
      name: UIApplication.didBecomeActiveNotification,
      object: nil
    )
  }

  deinit {
    NotificationCenter.default.removeObserver(self)
    stopInternal()
  }

  @objc private func handleResignActive() {
    guard !awaitingPermissionPrompt else { return }
    let wasCapturing = isCapturing
    stopInternal()
    if wasCapturing {
      channel.invokeMethod("onCaptureStopped", arguments: ["reason": "background"])
    }
  }

  @objc private func handleEnterBackground() {
    isBackgrounded = true
    guard !awaitingPermissionPrompt else { return }
    let wasCapturing = isCapturing
    stopInternal()
    if wasCapturing {
      channel.invokeMethod("onCaptureStopped", arguments: ["reason": "background"])
    }
  }

  @objc private func handleBecomeActive() {
    isBackgrounded = false
  }

  private func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    let args = call.arguments as? [String: Any] ?? [:]
    switch call.method {
    case "startWakeWordCapture":
      let requestPermission = (args["requestPermission"] as? Bool) ?? true
      if let lang = (args["language"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines),
         !lang.isEmpty {
        activeLanguage = lang
      }
      startCapture(requestPermission: requestPermission, result: result)

    case "stopWakeWordCapture":
      awaitingPermissionPrompt = false
      stopInternal()
      result(nil)

    case "openAppSettings":
      if let url = URL(string: UIApplication.openSettingsURLString) {
        DispatchQueue.main.async {
          UIApplication.shared.open(url)
        }
        result(true)
      } else {
        result(false)
      }

    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private func startCapture(requestPermission: Bool, result: @escaping FlutterResult) {
    DispatchQueue.main.async { [weak self] in
      guard let self else {
        result(false)
        return
      }
      if self.isBackgrounded {
        result(false)
        return
      }

      let speechStatus = SFSpeechRecognizer.authorizationStatus()
      let micStatus = AVAudioSession.sharedInstance().recordPermission

      if speechStatus == .denied || speechStatus == .restricted || micStatus == .denied {
        result(FlutterError(code: "permission_denied", message: "Permissão de microfone ou fala negada.", details: nil))
        return
      }

      if (speechStatus == .notDetermined || micStatus == .undetermined) && !requestPermission {
        result(FlutterError(code: "permission_denied", message: "Permissão de microfone ainda não concedida.", details: nil))
        return
      }

      if speechStatus == .notDetermined || micStatus == .undetermined {
        self.awaitingPermissionPrompt = true
        self.requestPermissions { [weak self] granted in
          guard let self else {
            result(false)
            return
          }
          self.awaitingPermissionPrompt = false
          if !granted {
            self.stopInternal()
            result(FlutterError(code: "permission_denied", message: "Permissão de microfone negada pelo usuário.", details: nil))
            return
          }
          if self.isBackgrounded {
            result(false)
            return
          }
          result(self.beginRecognitionSession())
        }
        return
      }

      result(self.beginRecognitionSession())
    }
  }

  private func requestPermissions(completion: @escaping (Bool) -> Void) {
    SFSpeechRecognizer.requestAuthorization { speechAuth in
      guard speechAuth == .authorized else {
        DispatchQueue.main.async { completion(false) }
        return
      }
      AVAudioSession.sharedInstance().requestRecordPermission { micGranted in
        DispatchQueue.main.async { completion(micGranted) }
      }
    }
  }

  private func beginRecognitionSession() -> Bool {
    stopInternal()

    let recognizer = SFSpeechRecognizer(locale: Locale(identifier: activeLanguage))
      ?? SFSpeechRecognizer(locale: Locale(identifier: "pt-BR"))
    guard let recognizer, recognizer.isAvailable, recognizer.supportsOnDeviceRecognition else {
      return false
    }
    speechRecognizer = recognizer

    do {
      let session = AVAudioSession.sharedInstance()
      try session.setCategory(.playAndRecord, mode: .measurement, options: [.duckOthers, .defaultToSpeaker])
      try session.setActive(true, options: .notifyOthersOnDeactivation)
    } catch {
      return false
    }

    let request = SFSpeechAudioBufferRecognitionRequest()
    request.requiresOnDeviceRecognition = true
    request.shouldReportPartialResults = true
    recognitionRequest = request

    let inputNode = audioEngine.inputNode
    let format = inputNode.outputFormat(forBus: 0)
    inputNode.removeTap(onBus: 0)
    inputNode.installTap(onBus: 0, bufferSize: 1024, format: format) { [weak self] buffer, _ in
      self?.recognitionRequest?.append(buffer)
    }

    audioEngine.prepare()
    do {
      try audioEngine.start()
    } catch {
      stopInternal()
      return false
    }

    isCapturing = true
    recognitionTask = recognizer.recognitionTask(with: request) { [weak self] speechResult, error in
      guard let self else { return }
      DispatchQueue.main.async {
        if let speechResult {
          let text = speechResult.bestTranscription.formattedString.trimmingCharacters(in: .whitespacesAndNewlines)
          if !text.isEmpty {
            self.latestTranscript = text
            if speechResult.isFinal {
              self.flushLatestTranscript()
            } else {
              self.schedulePartialFlush()
            }
          }
          if speechResult.isFinal && self.isCapturing && !self.isBackgrounded {
            _ = self.beginRecognitionSession()
          }
        }
        if error != nil && self.isCapturing && !self.isBackgrounded {
          self.stopInternal()
          self.channel.invokeMethod("onCaptureStopped", arguments: ["reason": "unavailable"])
        }
      }
    }
    return true
  }

  private func schedulePartialFlush() {
    partialFlushWorkItem?.cancel()
    let item = DispatchWorkItem { [weak self] in
      self?.flushLatestTranscript()
    }
    partialFlushWorkItem = item
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.75, execute: item)
  }

  private func flushLatestTranscript() {
    partialFlushWorkItem?.cancel()
    partialFlushWorkItem = nil
    guard isCapturing else { return }
    let text = latestTranscript.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !text.isEmpty else { return }
    latestTranscript = ""
    channel.invokeMethod("onTranscript", arguments: text)
  }

  private func stopInternal() {
    isCapturing = false
    partialFlushWorkItem?.cancel()
    partialFlushWorkItem = nil
    latestTranscript = ""

    if audioEngine.isRunning {
      audioEngine.stop()
    }
    audioEngine.inputNode.removeTap(onBus: 0)

    recognitionRequest?.endAudio()
    recognitionRequest = nil

    recognitionTask?.cancel()
    recognitionTask = nil
    speechRecognizer = nil
  }
}

// MARK: - OAuth 2.0 PKCE Browser Launcher (channel `projeto_leitor/oauth`)

final class OAuthBrowserBridge: NSObject, ASWebAuthenticationPresentationContextProviding {
  private let channel: FlutterMethodChannel
  private var currentSession: ASWebAuthenticationSession?

  init(messenger: FlutterBinaryMessenger) {
    channel = FlutterMethodChannel(name: "projeto_leitor/oauth", binaryMessenger: messenger)
    super.init()
    channel.setMethodCallHandler { [weak self] call, result in
      self?.handle(call, result: result)
    }
  }

  private func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    guard call.method == "authorize" else {
      result(FlutterMethodNotImplemented)
      return
    }
    let args = call.arguments as? [String: Any] ?? [:]
    guard let urlString = args["url"] as? String,
          let url = URL(string: urlString),
          let callbackScheme = (args["callbackScheme"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines),
          !callbackScheme.isEmpty else {
      result(FlutterError(code: "invalid_args", message: "Parâmetros OAuth inválidos.", details: nil))
      return
    }

    DispatchQueue.main.async { [weak self] in
      guard let self else {
        result(FlutterError(code: "cancelled", message: "Sessão encerrada.", details: nil))
        return
      }
      self.currentSession?.cancel()
      let session = ASWebAuthenticationSession(
        url: url,
        callbackURLScheme: callbackScheme
      ) { [weak self] callbackURL, error in
        self?.currentSession = nil
        if let callbackURL {
          result(callbackURL.absoluteString)
          return
        }
        if let authError = error as? ASWebAuthenticationSessionError,
           authError.code == .canceledLogin {
          result(FlutterError(code: "cancelled", message: "Autenticação cancelada pelo usuário.", details: nil))
          return
        }
        result(
          FlutterError(
            code: "oauth_failed",
            message: error?.localizedDescription ?? "Falha ao concluir autenticação OAuth.",
            details: nil
          )
        )
      }
      session.presentationContextProvider = self
      session.prefersEphemeralWebBrowserSession = false
      self.currentSession = session
      if !session.start() {
        self.currentSession = nil
        result(FlutterError(code: "launch_failed", message: "Não foi possível iniciar ASWebAuthenticationSession.", details: nil))
      }
    }
  }

  func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
    let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
    if let keyWindow = scenes.flatMap({ $0.windows }).first(where: { $0.isKeyWindow }) {
      return keyWindow
    }
    if let anyWindow = scenes.flatMap({ $0.windows }).first {
      return anyWindow
    }
    return ASPresentationAnchor()
  }
}

// MARK: - Network Metered / Wi-Fi Status (channel `projeto_leitor/network`)

final class NetworkStatusBridge: NSObject {
  private let channel: FlutterMethodChannel
  private let monitor = NWPathMonitor()
  private let queue = DispatchQueue(label: "com.projetoleitor.network.monitor")
  private var isUnmetered = true

  init(messenger: FlutterBinaryMessenger) {
    channel = FlutterMethodChannel(name: "projeto_leitor/network", binaryMessenger: messenger)
    super.init()
    monitor.pathUpdateHandler = { [weak self] path in
      let unmetered = (!path.isExpensive && !path.isConstrained) ||
        path.usesInterfaceType(.wifi) ||
        path.usesInterfaceType(.wiredEthernet)
      self?.isUnmetered = unmetered
    }
    monitor.start(queue: queue)
    channel.setMethodCallHandler { [weak self] call, result in
      if call.method == "isUnmetered" {
        result(self?.isUnmetered ?? true)
      } else {
        result(FlutterMethodNotImplemented)
      }
    }
  }

  deinit {
    monitor.cancel()
  }
}

// MARK: - On-Device Offline OCR (channel `projeto_leitor/ocr`)

final class OcrBridge: NSObject {
  private let channel: FlutterMethodChannel
  private let queue = DispatchQueue(label: "com.projetoleitor.ocr.vision", qos: .userInitiated)

  init(messenger: FlutterBinaryMessenger) {
    channel = FlutterMethodChannel(name: "projeto_leitor/ocr", binaryMessenger: messenger)
    super.init()
    channel.setMethodCallHandler { [weak self] call, result in
      self?.handle(call, result: result)
    }
  }

  private func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    guard call.method == "recognizeText" else {
      result(FlutterMethodNotImplemented)
      return
    }
    let args = call.arguments as? [String: Any] ?? [:]
    guard let typedData = args["pngBytes"] as? FlutterStandardTypedData,
          !typedData.data.isEmpty,
          let uiImage = UIImage(data: typedData.data),
          let cgImage = uiImage.cgImage else {
      result([String: Any]())
      return
    }

    queue.async {
      let request = VNRecognizeTextRequest { request, error in
        if let error {
          DispatchQueue.main.async {
            result(FlutterError(code: "OCR_FAILED", message: error.localizedDescription, details: nil))
          }
          return
        }
        let observations = request.results as? [VNRecognizedTextObservation] ?? []
        var lines: [[String: Any]] = []
        var fullTextParts: [String] = []

        for observation in observations {
          guard let candidate = observation.topCandidates(1).first else { continue }
          let text = candidate.string.trimmingCharacters(in: .whitespacesAndNewlines)
          if text.isEmpty { continue }
          fullTextParts.append(text)
          // Vision uses bottom-left origin; convert to top-left normalized [0..1].
          let box = observation.boundingBox
          lines.append([
            "text": text,
            "left": min(max(Double(box.minX), 0.0), 1.0),
            "top": min(max(Double(1.0 - box.maxY), 0.0), 1.0),
            "right": min(max(Double(box.maxX), 0.0), 1.0),
            "bottom": min(max(Double(1.0 - box.minY), 0.0), 1.0),
          ])
        }

        let payload: [String: Any] = [
          "text": fullTextParts.joined(separator: "\n"),
          "lines": lines,
        ]
        DispatchQueue.main.async {
          result(payload)
        }
      }
      request.recognitionLevel = .accurate
      request.usesLanguageCorrection = true
      request.recognitionLanguages = ["pt-BR", "en-US"]

      let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
      do {
        try handler.perform([request])
      } catch {
        DispatchQueue.main.async {
          result(FlutterError(code: "OCR_FAILED", message: error.localizedDescription, details: nil))
        }
      }
    }
  }
}
