import Flutter
import UIKit

@MainActor
protocol KeypadScene: AnyObject {
  var activationState: UIScene.ActivationState { get }
  var isCaptured: Bool { get }
  func observeCapture(_ changed: @escaping () -> Void) -> (@MainActor () -> Void)?
}

extension UIWindowScene: KeypadScene {
  var isCaptured: Bool {
    if #available(iOS 17.0, *) {
      let state = traitCollection.sceneCaptureState
      if state != .unspecified { return state == .active }
    }
    return screen.isCaptured
  }

  func observeCapture(_ changed: @escaping () -> Void) -> (@MainActor () -> Void)? {
    guard #available(iOS 17.0, *) else { return nil }
    let registration = registerForTraitChanges([UITraitSceneCaptureState.self]) {
      (_: UIWindowScene, _) in changed()
    }
    return { [weak self] in self?.unregisterForTraitChanges(registration) }
  }
}

// A view can move between windows without either window becoming key.
private final class WindowObserver: UIView {
  var onMove: (() -> Void)?

  override func didMoveToWindow() {
    super.didMoveToWindow()
    onMove?()
  }
}

public class SecureScrambleKeypadPlugin: NSObject, FlutterPlugin, FlutterStreamHandler {
  private static let methodChannelName = "secure_scramble_keypad/methods"
  private static let eventChannelName = "secure_scramble_keypad/events"

  private var activeProtectionCount = 0
  private var blurView: UIVisualEffectView?
  private var eventSink: FlutterEventSink?
  private var lastEmittedCaptureState: Bool?
  private weak var registrar: FlutterPluginRegistrar?
  private weak var hostWindow: UIWindow?
  private weak var hostScene: KeypadScene?
  private var windowObserver: WindowObserver?
  private var stopCapture: (@MainActor () -> Void)?
  // UIKit creates real scenes. Tests can model independent scenes on one simulator.
  var sceneForWindow: @MainActor (UIWindow) -> KeypadScene? = { $0.windowScene }

  public static func register(with registrar: FlutterPluginRegistrar) {
    let instance = SecureScrambleKeypadPlugin()
    instance.registrar = registrar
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
    tearDown()
  }

  public func detachFromEngine(for registrar: FlutterPluginRegistrar) {
    tearDown()
  }

  private func tearDown() {
    NotificationCenter.default.removeObserver(self)
    registrar = nil
    activeProtectionCount = 0
    eventSink = nil
    lastEmittedCaptureState = nil
    hostScene = nil
    hostWindow = nil

    // Engine teardown can run off main. Retain only the resources being removed.
    let stop = stopCapture
    let observer = windowObserver
    let overlay = blurView
    stopCapture = nil
    windowObserver = nil
    blurView = nil
    DispatchQueue.main.async {
      stop?()
      observer?.onMove = nil
      observer?.removeFromSuperview()
      overlay?.removeFromSuperview()
    }
  }

  public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    // Both channels use Flutter's default main-thread task queue.
    MainActor.assumeIsolated {
      switch call.method {
      case "enableScreenProtection":
        activeProtectionCount += 1
        refreshHost()
        result(nil)
      case "disableScreenProtection":
        if activeProtectionCount > 0 { activeProtectionCount -= 1 }
        if activeProtectionCount == 0 { removeBlurOverlay() }
        refreshHost()
        result(nil)
      case "getScreenProtectionStatus":
        guard activeProtectionCount > 0 else {
          result("inactive")
          return
        }
        refreshHost()
        guard let window = hostWindow else {
          result("pending")
          return
        }
        if call.arguments as? Bool == true && eventSink == nil {
          result("unavailable")
          return
        }
        let captured = hostScene?.isCaptured ?? window.screen.isCaptured
        result(captured ? "captured" : "operational")
      case "isScreenCaptured":
        // Allow an in-progress view attachment to finish before querying.
        DispatchQueue.main.async { [weak self] in
          guard let self, let host = self.resolveHost(self.owningView()) else {
            result(FlutterError(code: "host_unavailable",
              message: "Attach the Flutter view to a window before querying capture.", details: nil))
            return
          }
          self.refreshHost()
          result(host.scene?.isCaptured ?? host.window.screen.isCaptured)
        }
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  public func onListen(
    withArguments arguments: Any?,
    eventSink events: @escaping FlutterEventSink
  ) -> FlutterError? {
    eventSink = events
    lastEmittedCaptureState = nil
    MainActor.assumeIsolated { refreshHost() }
    return nil
  }

  public func onCancel(withArguments arguments: Any?) -> FlutterError? {
    eventSink = nil
    lastEmittedCaptureState = nil
    MainActor.assumeIsolated {
      stopCapture?()
      stopCapture = nil
      refreshHost()
    }
    return nil
  }

  // MARK: - Flutter host ownership

  @MainActor
  private func owningView() -> UIView? {
    guard let registrar else { return nil }
    // Flutter 3.27's headers lack the public registrar.viewController getter.
    let getter = NSSelectorFromString("viewController")
    if registrar.responds(to: getter) {
      let controller = registrar.perform(getter)?.takeUnretainedValue() as? UIViewController
      return controller?.viewIfLoaded
    }

    let app = UIApplication.shared
    var windows = app.connectedScenes.compactMap { $0 as? UIWindowScene }.flatMap { $0.windows }
    if let window = app.delegate?.window ?? nil { windows.append(window) }
    return Self.flutterView(in: windows, messenger: registrar.messenger())
  }

  @MainActor
  static func flutterView(in windows: [UIWindow], messenger: FlutterBinaryMessenger) -> UIView? {
    var controllers = windows.compactMap { $0.rootViewController }
    while let controller = controllers.popLast() {
      if let flutter = controller as? FlutterViewController, flutter.binaryMessenger === messenger {
        return flutter.viewIfLoaded
      }
      controllers.append(contentsOf: controller.children)
      if let presented = controller.presentedViewController { controllers.append(presented) }
    }
    return nil
  }

  @MainActor
  private func resolveHost(_ view: UIView?) -> (window: UIWindow, scene: KeypadScene?)? {
    guard let window = view?.window else { return nil }
    if let scene = sceneForWindow(window) {
      return scene.activationState == .unattached ? nil : (window, scene)
    }
    // Only a pre-scene app may use its delegate's own window without a scene.
    let app = UIApplication.shared
    guard app.connectedScenes.isEmpty, (app.delegate?.window ?? nil) === window else { return nil }
    return (window, nil)
  }

  @MainActor
  private func refreshHost() {
    let view = activeProtectionCount > 0 || eventSink != nil ? owningView() : nil
    if windowObserver?.superview !== view || (windowObserver != nil && view == nil) {
      windowObserver?.onMove = nil
      windowObserver?.removeFromSuperview()
      windowObserver = nil
      if let view {
        let observer = WindowObserver(frame: .zero)
        observer.isHidden = true
        view.addSubview(observer)
        observer.onMove = { [weak self] in self?.refreshHost() }
        windowObserver = observer
      }
    }

    let host = resolveHost(view)
    let window = host?.window
    let scene = host?.scene
    if hostWindow !== window || hostScene !== scene {
      stopCapture?()
      stopCapture = nil
      removeBlurOverlay()
      lastEmittedCaptureState = nil
      hostWindow = window
      hostScene = scene
    }

    guard let window else { return }
    let inactive = scene.map { $0.activationState != .foregroundActive }
      ?? (UIApplication.shared.applicationState != .active)
    if inactive { addBlurOverlay(to: window) }
    guard let sink = eventSink else { return }
    if stopCapture == nil {
      stopCapture = scene?.observeCapture { [weak self, weak scene] in
        guard let self, let scene, self.hostScene === scene else { return }
        self.refreshHost()
      }
    }
    let captured = scene?.isCaptured ?? window.screen.isCaptured
    if lastEmittedCaptureState != captured {
      lastEmittedCaptureState = captured
      sink(captured)
    }
  }

  // MARK: - Host lifecycle

  private func registerObservers() {
    for name in [
      UIScene.willDeactivateNotification, UIScene.didActivateNotification,
      UIScene.didDisconnectNotification,
      UIApplication.willResignActiveNotification, UIApplication.didBecomeActiveNotification,
      UIWindow.didBecomeVisibleNotification, UIWindow.didBecomeKeyNotification,
      UIScreen.capturedDidChangeNotification,
    ] {
      NotificationCenter.default.addObserver(
        self, selector: #selector(hostDidChange(_:)), name: name, object: nil)
    }
  }

  @MainActor
  @objc func hostDidChange(_ notification: Notification) {
    guard activeProtectionCount > 0 || eventSink != nil else { return }
    if notification.name == UIScreen.capturedDidChangeNotification,
      let screen = notification.object as? UIScreen, screen !== hostWindow?.screen {
      return
    }
    refreshHost()
    guard let window = hostWindow else { return }
    // Pre-scene applications use the application lifecycle for their own window.
    if let scene = hostScene {
      guard notification.object as AnyObject? === scene else { return }
    } else {
      guard notification.object as AnyObject? === UIApplication.shared else { return }
    }
    switch notification.name {
    case UIScene.willDeactivateNotification, UIApplication.willResignActiveNotification:
      addBlurOverlay(to: window)
    case UIScene.didActivateNotification, UIApplication.didBecomeActiveNotification:
      removeBlurOverlay()
    default:
      break
    }
  }

  @MainActor
  private func addBlurOverlay(to window: UIWindow) {
    guard activeProtectionCount > 0, blurView == nil else { return }
    let effect = UIBlurEffect(style: .systemMaterial)
    let overlay = UIVisualEffectView(effect: effect)
    overlay.frame = window.bounds
    overlay.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    overlay.isUserInteractionEnabled = false
    window.addSubview(overlay)
    self.blurView = overlay
  }

  @MainActor
  private func removeBlurOverlay() {
    blurView?.removeFromSuperview()
    blurView = nil
  }
}
