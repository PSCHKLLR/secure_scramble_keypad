import 'package:flutter_test/flutter_test.dart';
import 'package:secure_scramble_keypad/secure_scramble_keypad.dart';

void main() {
  test('protects its layout from external mutation', () {
    final digits = List<int>.generate(10, (index) => index);
    final state = KeypadState(layout: digits);

    digits[0] = 9;

    expect(state.layout.first, 0);
    expect(() => state.layout[0] = 5, throwsUnsupportedError);
  });
}
