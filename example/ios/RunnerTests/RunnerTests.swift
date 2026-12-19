import Flutter
import Testing
import UIKit

@testable import secure_scramble_keypad

// If your plugin has been explicitly set to "type: .dynamic" in the Package.swift,
// you will need to add your plugin as a dependency of RunnerTests within Xcode.

// This demonstrates a simple unit test of the Swift portion of this plugin's implementation.
//
// See https://developer.apple.com/xcode/swift-testing/ for more information about using
// Swift Testing.

@Suite(.serialized)
struct RunnerTests {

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
  @Test func removesBlurWhenEngineIsReleased() async throws {
    let window = try #require(
      UIApplication.shared.connectedScenes
        .compactMap { $0 as? UIWindowScene }
        .flatMap { $0.windows }
        .first(where: { $0.isKeyWindow }))
    let existingSubviews = window.subviews
    var engine: FlutterEngine? = FlutterEngine(name: "plugin-detach-test")
    let wasEngineReleased = { [weak engine] in engine == nil }
    try enableProtection(on: #require(engine))
    NotificationCenter.default.post(
      name: UIApplication.willResignActiveNotification,
      object: UIApplication.shared)
    await flushMainQueue()

    let overlay = try #require(
      window.subviews.first { view in
        view is UIVisualEffectView && !existingSubviews.contains { $0 === view }
      })
    defer { overlay.removeFromSuperview() }

    engine = nil
    await flushMainQueue()
    try #require(wasEngineReleased())
    #expect(overlay.superview == nil)
  }

  @MainActor
  @Test func removesBlurOnlyAfterLastProtectionAndSupportsReenable() async throws {
    let window = try #require(
      UIApplication.shared.connectedScenes
        .compactMap { $0 as? UIWindowScene }
        .flatMap { $0.windows }
        .first(where: { $0.isKeyWindow }))
    let existingSubviews = window.subviews
    let engine = FlutterEngine(name: "plugin-reference-count-test")
    try #require(engine.run())
    let registrar = try #require(engine.registrar(forPlugin: "SecureScrambleKeypadPlugin"))
    SecureScrambleKeypadPlugin.register(with: registrar)
    let plugin = try #require(
      engine.valuePublished(byPlugin: "SecureScrambleKeypadPlugin") as? SecureScrambleKeypadPlugin)

    setProtection(true, on: plugin)
    setProtection(true, on: plugin)
    NotificationCenter.default.post(
      name: UIApplication.willResignActiveNotification, object: UIApplication.shared)
    await flushMainQueue()
    let overlay = try #require(
      window.subviews.first { view in
        view is UIVisualEffectView && !existingSubviews.contains { $0 === view }
      })
    defer { overlay.removeFromSuperview() }

    setProtection(false, on: plugin)
    await flushMainQueue()
    #expect(overlay.superview === window)

    setProtection(false, on: plugin)
    await flushMainQueue()
    #expect(overlay.superview == nil)

    setProtection(true, on: plugin)
    NotificationCenter.default.post(
      name: UIApplication.willResignActiveNotification, object: UIApplication.shared)
    await flushMainQueue()
    let replacement = try #require(
      window.subviews.first { view in
        view is UIVisualEffectView && !existingSubviews.contains { $0 === view }
      })
    defer { replacement.removeFromSuperview() }
    #expect(replacement !== overlay)

    NotificationCenter.default.post(
      name: UIApplication.didBecomeActiveNotification, object: UIApplication.shared)
    await flushMainQueue()
    #expect(replacement.superview == nil)
  }

  @MainActor
  @Test func captureStreamWorksAtZeroProtectionAndAfterResubscribe() async throws {
    let engine = FlutterEngine(name: "plugin-capture-lifecycle-test")
    try #require(engine.run())
    let registrar = try #require(engine.registrar(forPlugin: "SecureScrambleKeypadPlugin"))
    SecureScrambleKeypadPlugin.register(with: registrar)
    let plugin = try #require(
      engine.valuePublished(byPlugin: "SecureScrambleKeypadPlugin") as? SecureScrambleKeypadPlugin)

    // One-shot capture queries and streams do not require blur protection.
    var query: Bool?
    plugin.handle(FlutterMethodCall(methodName: "isScreenCaptured", arguments: nil)) {
      query = $0 as? Bool
    }
    await flushMainQueue()
    let initialCapture = try #require(query)
    var events: [Bool] = []
    #expect(plugin.onListen(withArguments: nil, eventSink: {
      if let capture = $0 as? Bool { events.append(capture) }
    }) == nil)
    #expect(events == [initialCapture])

    setProtection(true, on: plugin)
    setProtection(false, on: plugin)
    NotificationCenter.default.post(
      name: UIApplication.didBecomeActiveNotification, object: UIApplication.shared)
    await flushMainQueue()
    #expect(events == [initialCapture])

    #expect(plugin.onCancel(withArguments: nil) == nil)
    NotificationCenter.default.post(
      name: UIApplication.didBecomeActiveNotification, object: UIApplication.shared)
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
  private func enableProtection(on engine: FlutterEngine) throws {
    try #require(engine.run())
    let key = "SecureScrambleKeypadPlugin"
    let registrar = try #require(engine.registrar(forPlugin: key))
    SecureScrambleKeypadPlugin.register(with: registrar)
    let plugin = try #require(engine.valuePublished(byPlugin: key) as? SecureScrambleKeypadPlugin)
    let call = FlutterMethodCall(methodName: "enableScreenProtection", arguments: nil)
    plugin.handle(call, result: { _ in })
  }

  @MainActor
  private func flushMainQueue() async {
    await withCheckedContinuation { continuation in
      DispatchQueue.main.async { continuation.resume() }
    }
  }
}
