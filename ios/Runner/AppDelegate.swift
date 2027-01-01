import Flutter
import UIKit
import Speech
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var speechRecognizer: SFSpeechRecognizer?
  private var speechTask: SFSpeechRecognitionTask?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    if #available(iOS 10.0, *) {
      UNUserNotificationCenter.current().delegate = self
    }
    application.registerForRemoteNotifications()
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "BananaEnglishApp")!
    let channel = FlutterMethodChannel(
      name: "app.channel.shared.data",
      binaryMessenger: registrar.messenger()
    )
    channel.setMethodCallHandler { call, result in
      if call.method == "openAppSettings" {
        if let url = URL(string: UIApplication.openSettingsURLString) {
          UIApplication.shared.open(url, options: [:], completionHandler: nil)
        }
        result(nil)
      } else if call.method == "hapticSuccess" {
        let generator = UINotificationFeedbackGenerator()
        generator.prepare()
        generator.notificationOccurred(.success)
        result(nil)
      } else if call.method == "hapticWarning" {
        let generator = UINotificationFeedbackGenerator()
        generator.prepare()
        generator.notificationOccurred(.warning)
        result(nil)
      } else if call.method == "prepareSpeech" {
        Self.authorizeSpeech { allowed in
          result(allowed)
        }
      } else if call.method == "transcribeSpeech" {
        guard let args = call.arguments as? [String: Any],
              let audio = args["audio"] as? FlutterStandardTypedData else {
          result(FlutterError(code: "BAD_AUDIO", message: nil, details: nil))
          return
        }
        let hints = args["hints"] as? [String] ?? []
        let locale = args["locale"] as? String ?? "en-US"
        self.transcribeSpeech(audio: audio.data, hints: hints, localeId: locale, result: result)
      } else {
        result(FlutterMethodNotImplemented)
      }
    }
  }

  private static func authorizeSpeech(completion: @escaping (Bool) -> Void) {
    let status = SFSpeechRecognizer.authorizationStatus()
    if status == .authorized {
      completion(true)
      return
    }
    if status == .denied || status == .restricted {
      completion(false)
      return
    }
    SFSpeechRecognizer.requestAuthorization { next in
      DispatchQueue.main.async { completion(next == .authorized) }
    }
  }

  private func transcribeSpeech(
    audio: Data,
    hints: [String],
    localeId: String,
    result: @escaping FlutterResult
  ) {
    Self.authorizeSpeech { allowed in
      guard allowed else {
        result(FlutterError(code: "SPEECH_DENIED", message: nil, details: nil))
        return
      }
      let locale = Locale(identifier: localeId)
      guard let recognizer = SFSpeechRecognizer(locale: locale) else {
        result(FlutterError(code: "SPEECH_UNAVAILABLE", message: nil, details: nil))
        return
      }
      self.speechTask?.cancel()
      self.speechRecognizer = recognizer
      DispatchQueue.global(qos: .userInitiated).async {
        do {
          let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
          try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
          let file = dir.appendingPathComponent("take.wav")
          try audio.write(to: file)
          DispatchQueue.main.async {
            self.runFileRecognition(
              recognizer: recognizer,
              file: file,
              dir: dir,
              hints: hints,
              result: result
            )
          }
        } catch {
          DispatchQueue.main.async {
            result(FlutterError(code: "SPEECH_WRITE", message: error.localizedDescription, details: nil))
          }
        }
      }
    }
  }

  private func runFileRecognition(
    recognizer: SFSpeechRecognizer,
    file: URL,
    dir: URL,
    hints: [String],
    result: @escaping FlutterResult
  ) {
    let request = SFSpeechURLRecognitionRequest(url: file)
    request.shouldReportPartialResults = false
    request.taskHint = .confirmation
    request.contextualStrings = hints
    if recognizer.supportsOnDeviceRecognition {
      request.requiresOnDeviceRecognition = true
    }

    var finished = false
    let finish: (String?, String?) -> Void = { text, code in
      DispatchQueue.main.async {
        guard !finished else { return }
        finished = true
        self.speechTask = nil
        try? FileManager.default.removeItem(at: dir)
        if let code {
          result(FlutterError(code: code, message: text, details: nil))
        } else {
          result(text ?? "")
        }
      }
    }

    let timeout = DispatchWorkItem {
      self.speechTask?.cancel()
      finish(nil, "SPEECH_TIMEOUT")
    }
    DispatchQueue.main.asyncAfter(deadline: .now() + 6, execute: timeout)

    speechTask = recognizer.recognitionTask(with: request) { speechResult, error in
      if let error {
        timeout.cancel()
        finish(error.localizedDescription, "SPEECH_FAILED")
        return
      }
      guard let speechResult, speechResult.isFinal else { return }
      timeout.cancel()
      finish(speechResult.bestTranscription.formattedString, nil)
    }
  }
}
