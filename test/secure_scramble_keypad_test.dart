import 'package:flutter_test/flutter_test.dart';
import 'package:secure_scramble_keypad/secure_scramble_keypad.dart';
import 'package:secure_scramble_keypad/secure_scramble_keypad_pigeon.dart';
import 'package:secure_scramble_keypad/secure_scramble_keypad_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

class MockSecureScrambleKeypadPlatform
    with MockPlatformInterfaceMixin
    implements SecureScrambleKeypadPlatform {
  @override
  Future<String?> getPlatformVersion() => Future.value('42');
}

void main() {
  final initialPlatform = SecureScrambleKeypadPlatform.instance;

  test('PigeonSecureScrambleKeypad is the default instance', () {
    expect(initialPlatform, isInstanceOf<PigeonSecureScrambleKeypad>());
  });

  test('getPlatformVersion', () async {
    SecureScrambleKeypad secureScrambleKeypadPlugin = SecureScrambleKeypad();
    MockSecureScrambleKeypadPlatform fakePlatform = MockSecureScrambleKeypadPlatform();
    SecureScrambleKeypadPlatform.instance = fakePlatform;

    expect(await secureScrambleKeypadPlugin.getPlatformVersion(), '42');
  });
}
