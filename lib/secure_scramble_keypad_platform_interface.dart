import 'package:plugin_platform_interface/plugin_platform_interface.dart';

import 'secure_scramble_keypad_pigeon.dart';

abstract class SecureScrambleKeypadPlatform extends PlatformInterface {
  /// Constructs a SecureScrambleKeypadPlatform.
  SecureScrambleKeypadPlatform() : super(token: _token);

  static final Object _token = Object();

  static SecureScrambleKeypadPlatform _instance = PigeonSecureScrambleKeypad();

  /// The instance of [SecureScrambleKeypadPlatform] to use.
  ///
  /// Defaults to [PigeonSecureScrambleKeypad].
  static SecureScrambleKeypadPlatform get instance => _instance;

  /// Platform-specific implementations should set this with their own
  /// platform-specific class that extends [SecureScrambleKeypadPlatform] when
  /// they register themselves.
  static set instance(SecureScrambleKeypadPlatform instance) {
    PlatformInterface.verifyToken(instance, _token);
    _instance = instance;
  }

  Future<String?> getPlatformVersion() {
    throw UnimplementedError('platformVersion() has not been implemented.');
  }
}
