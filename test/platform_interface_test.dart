import 'package:flutter_test/flutter_test.dart';
import 'package:secure_scramble_keypad/secure_scramble_keypad.dart';

class FakeKeypadPlatform extends SecureScrambleKeypadPlatform {
  @override
  Future<bool> isScreenCaptured() async {
    return true;
  }
}

void main() {
  test('can replcae the default implementation', () async {
    final original = SecureScrambleKeypadPlatform.instance;

    addTearDown(() {
      SecureScrambleKeypadPlatform.instance = original;
    });

    SecureScrambleKeypadPlatform.instance = FakeKeypadPlatform();

    final captured =
        await SecureScrambleKeypadPlatform.instance.isScreenCaptured();

    expect(captured, isTrue);
  });
}
