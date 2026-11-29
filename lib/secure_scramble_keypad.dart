
import 'secure_scramble_keypad_platform_interface.dart';

class SecureScrambleKeypad {
  Future<String?> getPlatformVersion() {
    return SecureScrambleKeypadPlatform.instance.getPlatformVersion();
  }
}
