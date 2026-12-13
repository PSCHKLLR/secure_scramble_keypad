import 'package:flutter_test/flutter_test.dart';
import 'package:secure_scramble_keypad/secure_scramble_keypad.dart';

void main() {
  test('initializes with an empty PIN and shuffled layout', () {
    final controller = KeypadController(pinLength: 6);
    addTearDown(controller.dispose);

    expect(controller.pinLength, 6);
    expect(controller.value.enteredLength, 0);
    expect(controller.value.isLocked, isFalse);
    expect(controller.value.isScreenCaptured, isFalse);
    expect(controller.value.errorMessage, isNull);
    expect(
        controller.value.layout,
        unorderedEquals(
          List.generate(10, (index) => index),
        ));
  });

  test('rejects invalid PIN lengths', () {
    expect(
      () => KeypadController(pinLength: 0),
      throwsArgumentError,
    );

    expect(
      () => KeypadController(pinLength: -1),
      throwsArgumentError,
    );
  });
}
