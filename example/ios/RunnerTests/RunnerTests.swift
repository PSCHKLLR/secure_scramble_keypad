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
}
