import Flutter
import UIKit

public class SecureScrambleKeypadPlugin: NSObject, FlutterPlugin, FlutterStreamHandler {
  private static let methodChannelName = "secure_scramble_keypad/methods"
  private static let eventChannelName = "secure_scramble_keypad/events"

  private var activeProtectionCount = 0
  private var blurView: UIVisualEffectView?
  private var eventSink: FlutterEventSink?
  private var lastEmittedCaptureState: Bool?
  private var observersRegistered = false
  private weak var observedCaptureScene: UIWindowScene?
  private var captureRegistration: Any? = nil

  public static func register(with registrar: FlutterPluginRegistrar) {
    let instance = SecureScrambleKeypadPlugin()
    registrar.publish(instance)

    let methodChannel = FlutterMethodChannel(
      name: methodChannelName,
      binaryMessenger: registrar.messenger()
    )
    registrar.addMethodCallDelegate(instance, channel: methodChannel)

    let eventChannel = FlutterEventChannel(
      name: eventChannelName,
      binaryMessenger: registrar.messenger()
    )
    eventChannel.setStreamHandler(instance)

    instance.registerObservers()
  }

  deinit {
    unregisterObservers()
    unregisterCaptureObserver()
  }

  public func detachFromEngine(for registrar: FlutterPluginRegistrar) {
    unregisterObservers()
    unregisterCaptureObserver()
    activeProtectionCount = 0
    eventSink = nil
    lastEmittedCaptureState = nil

    // Retain only the overlay until main-thread removal, even if the engine
    // releases the plugin before the queued block runs.
    guard let overlay = blurView else { return }
    blurView = nil
    DispatchQueue.main.async {
      overlay.removeFromSuperview()
    }
  }

  public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "enableScreenProtection":
      activeProtectionCount += 1
      result(nil)

    case "disableScreenProtection":
      if activeProtectionCount > 0 {
        activeProtectionCount -= 1
      }
      if activeProtectionCount == 0 {
        DispatchQueue.main.async { [weak self] in
          self?.removeBlurOverlay()
        }
      }
      result(nil)

    case "isScreenCaptured":
      DispatchQueue.main.async { [weak self] in
        result(self?.isCurrentlyCaptured() ?? false)
      }

    default:
      result(FlutterMethodNotImplemented)
    }
  }

  // MARK: - FlutterStreamHandler

  public func onListen(
    withArguments arguments: Any?,
    eventSink events: @escaping FlutterEventSink
  ) -> FlutterError? {
    self.eventSink = events
    self.lastEmittedCaptureState = nil

    // The event channel uses Flutter's default main-thread task queue.
    MainActor.assumeIsolated {
      registerCaptureObserver()
      emitCaptureStateIfChanged()
    }

    return nil
  }

  public func onCancel(withArguments arguments: Any?) -> FlutterError? {
    self.eventSink = nil
    self.lastEmittedCaptureState = nil

    unregisterCaptureObserver()

    return nil
  }

  // MARK: - Notification Observers

  private func unregisterCaptureObserver() {
    let scene = observedCaptureScene
    let registration = captureRegistration
    observedCaptureScene = nil
    captureRegistration = nil

    guard #available(iOS 17.0, *),
      let scene,
      let registration = registration as? any UITraitChangeRegistration
    else { return }

    if Thread.isMainThread {
      MainActor.assumeIsolated {
        scene.unregisterForTraitChanges(registration)
      }
    } else {
      // Deinitialization can run off the main thread.
      DispatchQueue.main.async {
        scene.unregisterForTraitChanges(registration)
      }
    }
  }

  @MainActor
  private func registerCaptureObserver() {
    guard #available(iOS 17.0, *),
      let scene = activeWindowScene()
    else { return }

    guard observedCaptureScene !== scene || captureRegistration == nil else { return }

    unregisterCaptureObserver()
    observedCaptureScene = scene

    captureRegistration = scene.registerForTraitChanges([UITraitSceneCaptureState.self]) {
      [weak self] (_: UIWindowScene, _) in
      self?.emitCaptureStateIfChanged()
    }
  }

  private func registerObservers() {
    guard !observersRegistered else { return }
    observersRegistered = true

    let center = NotificationCenter.default
    center.addObserver(
      self,
      selector: #selector(handleWillResignActive),
      name: UIApplication.willResignActiveNotification,
      object: nil
    )
    center.addObserver(
      self,
      selector: #selector(handleDidBecomeActive),
      name: UIApplication.didBecomeActiveNotification,
      object: nil
    )
    center.addObserver(
      self,
      selector: #selector(handleScreenCaptureDidChange),
      name: UIScreen.capturedDidChangeNotification,
      object: nil
    )
  }

  private func unregisterObservers() {
    guard observersRegistered else { return }
    observersRegistered = false
    NotificationCenter.default.removeObserver(self)
  }

  @objc private func handleWillResignActive() {
    guard activeProtectionCount > 0 else { return }
    DispatchQueue.main.async { [weak self] in
      self?.addBlurOverlay()
    }
  }

  @objc private func handleDidBecomeActive() {
    DispatchQueue.main.async { [weak self] in
      guard let self = self else { return }
      self.removeBlurOverlay()

      if self.eventSink != nil {
        self.registerCaptureObserver()
      }

      self.emitCaptureStateIfChanged()
    }
  }

  @objc private func handleScreenCaptureDidChange() {
    DispatchQueue.main.async { [weak self] in
      self?.emitCaptureStateIfChanged()
    }
  }

  // MARK: - Privacy Overlay & Capture Detection

  private func activeWindowScene() -> UIWindowScene? {
    let scenes = UIApplication.shared.connectedScenes
      .compactMap { $0 as? UIWindowScene }
    return scenes.first(where: { $0.activationState == .foregroundActive })
      ?? scenes.first(where: { $0.activationState == .foregroundInactive })
      ?? scenes.first
  }

  private func activeKeyWindow() -> UIWindow? {
    guard let scene = activeWindowScene() else { return nil }
    return scene.windows.first(where: { $0.isKeyWindow }) ?? scene.windows.first
  }

  private func addBlurOverlay() {
    guard activeProtectionCount > 0, blurView == nil, let window = activeKeyWindow() else {
      return
    }
    let effect = UIBlurEffect(style: .systemMaterial)
    let overlay = UIVisualEffectView(effect: effect)
    overlay.frame = window.bounds
    overlay.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    overlay.isUserInteractionEnabled = false
    window.addSubview(overlay)
    self.blurView = overlay
  }

  private func removeBlurOverlay() {
    blurView?.removeFromSuperview()
    blurView = nil
  }

  private func isCurrentlyCaptured() -> Bool {
    guard let scene = activeWindowScene() else { return false }
    if #available(iOS 17.0, *) {
      let state = scene.traitCollection.sceneCaptureState
      if state != .unspecified {
        return state == .active
      }
    }
    return scene.screen.isCaptured
  }

  private func emitCaptureStateIfChanged() {
    guard let sink = eventSink else { return }
    let captured = isCurrentlyCaptured()
    if lastEmittedCaptureState != captured {
      lastEmittedCaptureState = captured
      sink(captured)
    }
  }
}
