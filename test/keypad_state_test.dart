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

  test('copyWith preserves unchanged properties', () {
    final state = KeypadState(
      layout: List<int>.generate(10, (index) => index),
      enteredLength: 3,
      errorMessage: 'Invalid PIN',
    );

    final updated = state.copyWith(isLocked: true);

    expect(updated.isLocked, isTrue);
    expect(updated.enteredLength, 3);
    expect(updated.errorMessage, 'Invalid PIN');
    expect(updated.layout, state.layout);
    expect(state.isLocked, isFalse);
  });

  test('copyWith can replace and clear errors', () {
    final state = KeypadState(
      layout: List<int>.generate(10, (index) => index),
      errorMessage: 'Invalid PIN',
    );

    final updated = state.copyWith(errorMessage: 'Expired');
    final cleared = updated.copyWith(clearError: true);

    expect(updated.errorMessage, 'Expired');
    expect(cleared.errorMessage, isNull);
    expect(state.errorMessage, 'Invalid PIN');
  });

  test('reuses immutable layout unless replaced', () {
    final state = KeypadState(
      layout: List.generate(10, (index) => index),
    );

    final updated = state.copyWith(isLocked: true);
    expect(updated.layout, same(state.layout));

    final replacement = List.generate(10, (index) => 9 - index);
    final shuffled = state.copyWith(layout: replacement);

    replacement[0] = 0;
    expect(shuffled.layout.first, 9);
    expect(() => shuffled.layout[0] = 5, throwsUnsupportedError);
  });
}
