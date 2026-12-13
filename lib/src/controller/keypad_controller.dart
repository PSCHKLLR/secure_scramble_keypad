import 'package:flutter/foundation.dart';
import 'package:secure_scramble_keypad/secure_scramble_keypad.dart';
import 'package:secure_scramble_keypad/src/controller/secure_shuffler.dart';

final class KeypadController extends ValueNotifier<KeypadState> {
  final int pinLength;
  final List<int> _pinBuffer;

  bool _isDisposed = false;

  KeypadController({required this.pinLength})
      : _pinBuffer = _createBuffer(pinLength),
        super(
          KeypadState(
            layout: SecureShuffler().shuffleDigits(),
          ),
        );

  static List<int> _createBuffer(int length) {
    if (length <= 0) {
      throw ArgumentError.value(
          length, 'pinLength', 'PIN length must be greater than zero.');
    }

    return List<int>.filled(length, 0, growable: false);
  }

  @override
  void dispose() {
    if (_isDisposed) return;

    _isDisposed = true;
    _pinBuffer.fillRange(0, _pinBuffer.length, 0);
    super.dispose();
  }
}
