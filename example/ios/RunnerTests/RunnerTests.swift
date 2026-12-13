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
