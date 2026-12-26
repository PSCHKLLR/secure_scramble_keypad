import Flutter
import Testing
import UIKit

@testable import secure_scramble_keypad

@MainActor
private final class TestScene: KeypadScene {
  var activationState = UIScene.ActivationState.foregroundActive
  var isCaptured = false
  var changed: (() -> Void)?

  func observeCapture(_ changed: @escaping () -> Void) -> (@MainActor () -> Void)? {
    self.changed = changed
    return { [weak self] in self?.changed = nil }
  }
}

@Suite(.serialized)
struct RunnerTests {
  @MainActor
  @Test func headlessEngineDoesNotUseAnotherWindowsScene() async throws {
    let window = try #require(
      UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        .flatMap { $0.windows }.first(where: { $0.isKeyWindow }))
    let existingSubviews = window.subviews
    let engine = FlutterEngine(name: "headless")
    let plugin = try register(engine)
    setProtection(true, on: plugin)
    var events: [Bool] = []
    _ = plugin.onListen(withArguments: nil) { if let value = $0 as? Bool { events.append(value) } }
    NotificationCenter.default.post(
      name: UIApplication.willResignActiveNotification, object: UIApplication.shared)
    await flushMainQueue()
    let result = await query(plugin)
    #expect((result as? FlutterError)?.code == "host_unavailable")
    #expect(events.isEmpty)
    #expect(!window.subviews.contains { $0 is UIVisualEffectView && !existingSubviews.contains($0) })
    _ = plugin.onCancel(withArguments: nil)
    setProtection(false, on: plugin)
    await flushMainQueue()
  }

  @MainActor
  @Test func publishesPluginForEngineDetach() throws {
    let engine = FlutterEngine(name: "plugin-publication-test")
    try #require(engine.run())
    let key = "SecureScrambleKeypadPlugin"
    let registrar = try #require(engine.registrar(forPlugin: key))
    SecureScrambleKeypadPlugin.register(with: registrar)
    #expect(engine.valuePublished(byPlugin: key) is SecureScrambleKeypadPlugin)
  }

  @MainActor
  @Test func protectionStatusWaitsForTheEngineView() throws {
    let engine = FlutterEngine(name: "protection-status-test")
    let plugin = try register(engine)
    let window = try makeWindow()
    let scene = TestScene()
    plugin.sceneForWindow = { _ in scene }
    func status(monitoring: Bool = false) -> String? {
      var value: String?
      plugin.handle(FlutterMethodCall(methodName: "getScreenProtectionStatus", arguments: monitoring)) {
        value = $0 as? String
      }
      return value
    }

    #expect(status() == "inactive")
    setProtection(true, on: plugin)
    #expect(status() == "pending")
    let controller = FlutterViewController(engine: engine, nibName: nil, bundle: nil)
    window.addSubview(controller.view)
    defer { controller.view.removeFromSuperview() }
    #expect(status() == "operational")
    #expect(status(monitoring: true) == "unavailable")
    _ = plugin.onListen(withArguments: nil) { _ in }
    scene.isCaptured = true
    #expect(status(monitoring: true) == "captured")
    _ = plugin.onCancel(withArguments: nil)
    setProtection(false, on: plugin)
    #expect(status() == "inactive")
  }

  @MainActor
  @Test func removesBlurWhenEngineIsReleased() async throws {
    let window = try makeWindow()
    var engine: FlutterEngine? = FlutterEngine(name: "plugin-detach-test")
    let wasEngineReleased = { [weak engine] in engine == nil }
    let plugin = try register(#require(engine))
    var controller: FlutterViewController? = FlutterViewController(
      engine: try #require(engine), nibName: nil, bundle: nil)
    window.addSubview(try #require(controller?.view))
    _ = plugin.onListen(withArguments: nil) { _ in }
    setProtection(true, on: plugin)
    post(UIScene.willDeactivateNotification, to: window.windowScene)
    await flushMainQueue()
    let overlay = try #require(blur(in: window))
    defer { overlay.removeFromSuperview() }

    controller = nil
    engine = nil
    await flushMainQueue()
    try #require(wasEngineReleased())
    #expect(overlay.superview == nil)
  }

  @MainActor
  @Test func removesBlurOnlyAfterLastProtectionAndSupportsReenable() async throws {
    let window = try makeWindow()
    let engine = FlutterEngine(name: "plugin-reference-count-test")
    let plugin = try register(engine)
    let controller = FlutterViewController(engine: engine, nibName: nil, bundle: nil)
    window.addSubview(controller.view)
    defer { controller.view.removeFromSuperview() }

    setProtection(true, on: plugin)
    setProtection(true, on: plugin)
    post(UIScene.willDeactivateNotification, to: window.windowScene)
    await flushMainQueue()
    let overlay = try #require(blur(in: window))
    defer { overlay.removeFromSuperview() }

    setProtection(false, on: plugin)
    await flushMainQueue()
    #expect(overlay.superview === window)

    setProtection(false, on: plugin)
    await flushMainQueue()
    #expect(overlay.superview == nil)

    setProtection(true, on: plugin)
    post(UIScene.willDeactivateNotification, to: window.windowScene)
    await flushMainQueue()
    let replacement = try #require(blur(in: window))
    defer { replacement.removeFromSuperview() }
    #expect(replacement !== overlay)

    post(UIScene.didActivateNotification, to: window.windowScene)
    await flushMainQueue()
    #expect(replacement.superview == nil)
  }

  @MainActor
  @Test func captureStreamWorksAtZeroProtectionAndAfterResubscribe() async throws {
    let window = try makeWindow()
    let engine = FlutterEngine(name: "plugin-capture-lifecycle-test")
    let plugin = try register(engine)
    let controller = FlutterViewController(engine: engine, nibName: nil, bundle: nil)
    window.addSubview(controller.view)
    defer { controller.view.removeFromSuperview() }

    // One-shot capture queries and streams do not require blur protection.
    let result = await query(plugin)
    let initialCapture = try #require(result as? Bool)
    var events: [Bool] = []
    #expect(plugin.onListen(withArguments: nil, eventSink: {
      if let capture = $0 as? Bool { events.append(capture) }
    }) == nil)
    #expect(events == [initialCapture])

    setProtection(true, on: plugin)
    setProtection(false, on: plugin)
    post(UIScene.didActivateNotification, to: window.windowScene)
    await flushMainQueue()
    #expect(events == [initialCapture])

    #expect(plugin.onCancel(withArguments: nil) == nil)
    post(UIScene.didActivateNotification, to: window.windowScene)
    await flushMainQueue()
    #expect(events == [initialCapture])

    var resubscribed: [Bool] = []
    #expect(plugin.onListen(withArguments: nil, eventSink: {
      if let capture = $0 as? Bool { resubscribed.append(capture) }
    }) == nil)
    #expect(resubscribed == [initialCapture])
    #expect(events == [initialCapture])
    #expect(plugin.onCancel(withArguments: nil) == nil)
  }

  @MainActor
  private func setProtection(_ enabled: Bool, on plugin: SecureScrambleKeypadPlugin) {
    let method = enabled ? "enableScreenProtection" : "disableScreenProtection"
    plugin.handle(FlutterMethodCall(methodName: method, arguments: nil)) { _ in }
  }

  @MainActor
  @Test func followsHostAcrossScenesAndIgnoresUnrelatedFocus() async throws {
    let first = try makeWindow()
    let second = try makeWindow()
    let a = TestScene()
    let b = TestScene()
    b.isCaptured = true
    let engine = FlutterEngine(name: "moving-host")
    let plugin = try register(engine)
    plugin.sceneForWindow = { [weak first] in $0 === first ? a : b }
    let controller = FlutterViewController(engine: engine, nibName: nil, bundle: nil)
    controller.loadViewIfNeeded()
    setProtection(true, on: plugin)
    var events: [Bool] = []
    _ = plugin.onListen(withArguments: nil) { if let value = $0 as? Bool { events.append(value) } }
    #expect(events.isEmpty)

    first.addSubview(controller.view)
    #expect(events == [false])
    plugin.hostDidChange(Notification(name: UIWindow.didBecomeKeyNotification, object: second))
    let stale = try #require(a.changed)
    #expect(b.changed == nil)
    plugin.hostDidChange(Notification(name: UIScene.willDeactivateNotification, object: b))
    #expect(blur(in: first) == nil)
    plugin.hostDidChange(Notification(name: UIScene.willDeactivateNotification, object: a))
    plugin.hostDidChange(Notification(name: UIScene.didActivateNotification, object: b))
    #expect(blur(in: first) != nil)
    #expect(blur(in: second) == nil)

    second.addSubview(controller.view)
    #expect(blur(in: first) == nil)
    #expect(a.changed == nil)
    #expect(b.changed != nil)
    #expect(events == [false, true])
    let result = await query(plugin)
    #expect(result as? Bool == true)
    b.isCaptured = false
    stale()
    #expect(events == [false, true])
    b.isCaptured = true
    plugin.hostDidChange(Notification(name: UIScene.willDeactivateNotification, object: a))
    #expect(blur(in: second) == nil)
    b.isCaptured = false
    b.changed?()
    #expect(events == [false, true, false])

    plugin.hostDidChange(Notification(name: UIScene.willDeactivateNotification, object: b))
    #expect(blur(in: second) != nil)
    controller.view.removeFromSuperview()
    #expect(blur(in: second) == nil)
    #expect(b.changed == nil)
    #expect(events == [false, true, false])
    first.addSubview(controller.view)
    #expect(events == [false, true, false, false])
    a.activationState = .unattached
    plugin.hostDidChange(Notification(name: UIScene.didDisconnectNotification, object: a))
    #expect(a.changed == nil)
    let disconnected = await query(plugin)
    #expect((disconnected as? FlutterError)?.code == "host_unavailable")
    a.activationState = .foregroundInactive
    plugin.hostDidChange(Notification(name: UIWindow.didBecomeVisibleNotification, object: first))
    #expect(blur(in: first) != nil)
    a.activationState = .foregroundActive
    plugin.hostDidChange(Notification(name: UIScene.didActivateNotification, object: a))
    #expect(blur(in: first) == nil)
    #expect(a.changed != nil)
    _ = plugin.onCancel(withArguments: nil)
    #expect(a.changed == nil)
    setProtection(false, on: plugin)
  }

  @MainActor
  @Test func legacyLookupMatchesMessengerInEitherWindowOrder() throws {
    let first = try makeWindow()
    let second = try makeWindow()
    let a = FlutterEngine(name: "first")
    let b = FlutterEngine(name: "second")
    try #require(a.run())
    try #require(b.run())
    let owner = FlutterViewController(engine: a, nibName: nil, bundle: nil)
    let other = FlutterViewController(engine: b, nibName: nil, bundle: nil)
    first.rootViewController = UINavigationController(rootViewController: owner)
    second.rootViewController = other
    owner.loadViewIfNeeded()
    other.loadViewIfNeeded()
    for windows in [[first, second], [second, first]] {
      let view = SecureScrambleKeypadPlugin.flutterView(in: windows, messenger: a.binaryMessenger)
      #expect(view === owner.view)
    }
    let missing = SecureScrambleKeypadPlugin.flutterView(in: [second], messenger: a.binaryMessenger)
    #expect(missing == nil)
  }

  @MainActor
  private func makeWindow() throws -> UIWindow {
    let scene = try #require(
      UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
    return UIWindow(windowScene: scene)
  }

  @MainActor
  private func blur(in window: UIWindow) -> UIView? {
    window.subviews.first { $0 is UIVisualEffectView }
  }

  @MainActor
  private func post(_ name: Notification.Name, to scene: AnyObject?) {
    NotificationCenter.default.post(name: name, object: scene)
  }

  @MainActor
  private func query(_ plugin: SecureScrambleKeypadPlugin) async -> Any? {
    var value: Any?
    plugin.handle(FlutterMethodCall(methodName: "isScreenCaptured", arguments: nil)) { value = $0 }
    await flushMainQueue()
    return value
  }

  @MainActor
  private func register(_ engine: FlutterEngine) throws -> SecureScrambleKeypadPlugin {
    try #require(engine.run())
    let key = "SecureScrambleKeypadPlugin"
    let registrar = try #require(engine.registrar(forPlugin: key))
    SecureScrambleKeypadPlugin.register(with: registrar)
    return try #require(engine.valuePublished(byPlugin: key) as? SecureScrambleKeypadPlugin)
  }

  @MainActor
  private func flushMainQueue() async {
    await withCheckedContinuation { continuation in
      DispatchQueue.main.async { continuation.resume() }
    }
  }
}
