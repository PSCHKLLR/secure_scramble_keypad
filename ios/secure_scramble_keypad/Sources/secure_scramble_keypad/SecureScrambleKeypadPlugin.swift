import Flutter
import UIKit

public class SecureScrambleKeypadPlugin: NSObject, FlutterPlugin, SecureScrambleKeypadPluginApi {
  public static func register(with registrar: FlutterPluginRegistrar) {
    let instance = SecureScrambleKeypadPlugin()
    SecureScrambleKeypadPluginApiSetup.setUp(binaryMessenger: registrar.messenger(), api: instance)
  }

  public func getPlatformVersion() throws -> String {
    return "iOS " + UIDevice.current.systemVersion
  }
}
