import 'package:flutter/foundation.dart';
import 'package:secure_scramble_keypad/secure_scramble_keypad.dart';
import 'package:secure_scramble_keypad/src/controller/secure_shuffler.dart';
import 'dart:ui' show AppLifecycleState;

final class KeypadController extends ValueNotifier<KeypadState> {
  final int pinLength;
  final List<int> _pinBuffer;

  bool _isDisposed = false;
  bool _isManuallyLocked = false;
  ValueChanged<String>? _completionCallback;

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

  void lock() {
    if (_isDisposed || _isManuallyLocked) return;

    _isManuallyLocked = true;

    if (value.isLocked) return;

    super.value = value.copyWith(isLocked: true);
  }

  void unlock() {
    if (_isDisposed || !_isManuallyLocked) return;

    _isManuallyLocked = false;

    if (value.isScreenCaptured) return;

    super.value = value.copyWith(isLocked: false);
  }

  void handleScreenCaptureChanged(bool captured) {
    if (_isDisposed || value.isScreenCaptured == captured) return;

    if (captured) {
      _wipeBuffer();
      assert(_pinBuffer.every((digit) => digit == 0));
    }

    super.value = value.copyWith(
        isScreenCaptured: captured,
        isLocked: _isManuallyLocked || captured,
        enteredLength: captured ? 0 : value.enteredLength);
  }

  void handleAppLifecycleChanged(AppLifecycleState state,
      {KeypadLifecycleClearPolicy policy =
          KeypadLifecycleClearPolicy.onBackground}) {
    if (_isDisposed) return;
    if (policy == KeypadLifecycleClearPolicy.none) return;

    final isBackground = state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached;

    final shouldClearOnInactive =
        policy == KeypadLifecycleClearPolicy.onInactive &&
            state == AppLifecycleState.inactive;

    if (isBackground || shouldClearOnInactive) clear();
  }

  void setError(String? message) {
    if (_isDisposed) return;
    if (value.errorMessage == message) return;

    super.value =
        value.copyWith(errorMessage: message, clearError: message == null);
  }

  void reshuffle() {
    if (_isDisposed) return;
    if (value.isLocked || value.isScreenCaptured) return;

    final layout = SecureShuffler().shuffleDigits();

    super.value = value.copyWith(layout: layout);
  }

  void addDigit(int digit, {ValueChanged<String>? onCompleted}) {
    if (_isDisposed) return;
    if (value.isLocked || value.isScreenCaptured) return;
    if (value.enteredLength >= pinLength) return;

    if (digit < 0 || digit > 9) {
      throw RangeError.range(digit, 0, 9, 'digit');
    }

    final index = value.enteredLength;

    if (index == 0) {
      _completionCallback = onCompleted;
    }

    _pinBuffer[index] = digit;

    final nextState = value.copyWith(
      enteredLength: index + 1,
      clearError: true,
    );

    super.value = nextState;

    if (nextState.enteredLength != pinLength) return;
    if (_isDisposed || !identical(value, nextState)) return;

    final callback = _completionCallback;
    if (callback == null) return;

    callback(_pinBuffer.join());
  }

  void backspace() {
    if (_isDisposed) return;
    if (value.isLocked || value.isScreenCaptured) return;
    if (value.enteredLength == 0) return;

    final index = value.enteredLength - 1;
    _pinBuffer[index] = 0;

    if (index == 0) {
      _completionCallback = null;
    }

    assert(_pinBuffer[index] == 0, 'Removed PIN digit must be overwritten.');

    super.value = value.copyWith(enteredLength: index);
  }

  void clear() {
    if (_isDisposed) return;

    _wipeBuffer();
    assert(
      _pinBuffer.every((digit) => digit == 0),
      'PIN buffer must be zeroed after clearing.',
    );

    if (value.enteredLength == 0) return;

    super.value = value.copyWith(enteredLength: 0);
  }

  @override
  set value(KeypadState newValue) {
    throw UnsupportedError('Use KeypadController methods to update state.');
  }

  void _wipeBuffer() {
    _pinBuffer.fillRange(0, _pinBuffer.length, 0);
    _completionCallback = null;
  }

  @override
  void dispose() {
    if (_isDisposed) return;

    _isDisposed = true;
    _wipeBuffer();
    assert(
      _pinBuffer.every((digit) => digit == 0),
      'PIN buffer must be zeroed before disposal.',
    );
    super.dispose();
  }
}
