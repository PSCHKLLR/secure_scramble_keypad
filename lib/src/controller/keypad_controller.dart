import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:secure_scramble_keypad/secure_scramble_keypad.dart';
import 'package:secure_scramble_keypad/src/controller/secure_shuffler.dart';
import 'dart:ui' show AppLifecycleState;

/// Manages one PIN entry and exposes its [KeypadState] to listeners.
///
/// Read [value] for the shuffled layout, count, locks and errors. The digits
/// stay in a private buffer until submission. Use a separate controller for
/// each independent entry and call [dispose] when its owner is removed.
final class KeypadController extends ValueNotifier<KeypadState> {
  /// Number of accepted digits needed to complete an entry.
  final int pinLength;
  final List<int> _pinBuffer;

  bool _isDisposed = false;
  bool _isManuallyLocked = false;
  bool _isSubmitting = false;
  bool _externalCapture = false;
  final _captureOwners = Set<Object>.identity();
  bool _deferCaptureNotification = false;
  bool _captureNotificationPending = false;
  int _privacyRevision = 0;

  /// Increases when entry ends, capture begins or a lifecycle policy clears input.
  ///
  /// A key built before that change must ignore taps from its old callback,
  /// even if the entry was already empty.
  int get privacyRevision => _privacyRevision;
  FutureOr<void> Function(String)? _completionCallback;

  /// Starts with an empty entry and a randomly shuffled digit layout.
  ///
  /// Throws [ArgumentError] if [pinLength] is less than one.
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

  /// Blocks digit entry, backspace and shuffling until [unlock] is called.
  ///
  /// The current entry is preserved. Use [clear] to discard it.
  void lock() {
    if (_isDisposed || _isManuallyLocked) return;

    _isManuallyLocked = true;

    if (value.isLocked) return;

    super.value = value.copyWith(isLocked: true);
  }

  /// Releases the manual lock set by [lock].
  ///
  /// Capture and pending submission each keep input locked independently.
  void unlock() {
    if (_isDisposed || !_isManuallyLocked) return;

    _isManuallyLocked = false;

    if (value.isScreenCaptured || _isSubmitting) return;

    super.value = value.copyWith(isLocked: false);
  }

  /// Updates capture state and clears the entry when capture begins.
  ///
  /// Input stays locked during capture. Ending capture preserves any manual
  /// or submission lock. A mounted keypad tracks its native capture session
  /// separately; this method cannot clear a capture reported by that session.
  void handleScreenCaptureChanged(bool captured) {
    if (_isDisposed || _externalCapture == captured) return;
    _externalCapture = captured;
    _updateCapture();
  }

  void _updateCapture({bool deferNotification = false}) {
    final captured = _externalCapture || _captureOwners.isNotEmpty;
    if (_isDisposed || value.isScreenCaptured == captured) return;

    if (captured) {
      _privacyRevision++;
      _wipeBuffer();
      assert(_pinBuffer.every((digit) => digit == 0));
    }

    _deferCaptureNotification = deferNotification;
    try {
      super.value = value.copyWith(
          isScreenCaptured: captured,
          isLocked: _isManuallyLocked || captured || _isSubmitting,
          enteredLength: captured ? 0 : value.enteredLength);
    } finally {
      _deferCaptureNotification = false;
    }
  }

  @override
  void notifyListeners() {
    if (_deferCaptureNotification) {
      // Capture ownership changes synchronously during widget replacement or
      // disposal. Defer notifying external listeners until the frame exits.
      if (_captureNotificationPending) return;
      _captureNotificationPending = true;
      scheduleMicrotask(() {
        if (_isDisposed || !_captureNotificationPending) return;
        _captureNotificationPending = false;
        super.notifyListeners();
      });
      return;
    }
    _captureNotificationPending = false;
    super.notifyListeners();
  }

  /// Clears the entry if [state] matches [policy].
  ///
  /// The default clears on hidden, paused and detached transitions. A matching
  /// transition also invalidates old key callbacks when the entry is empty.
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

    if (isBackground || shouldClearOnInactive) {
      if (value.enteredLength == 0) {
        _privacyRevision++;
        notifyListeners();
      } else {
        clear();
      }
    }
  }

  /// Sets the error shown by consumers of [KeypadState.errorMessage].
  ///
  /// Pass null to dismiss it. The next accepted digit also clears the error.
  /// Keep the PIN out of the message.
  void setError(String? message) {
    if (_isDisposed) return;
    if (value.errorMessage == message) return;

    super.value =
        value.copyWith(errorMessage: message, clearError: message == null);
  }

  /// Randomizes digit positions without changing the entry.
  ///
  /// Ignored while input is locked. A digit may stay in its previous position.
  void reshuffle() {
    if (_isDisposed) return;
    if (value.isLocked || value.isScreenCaptured) return;

    final layout = SecureShuffler().shuffleDigits();

    super.value = value.copyWith(layout: layout);
  }

  /// Appends [digit] and optionally reshuffles after each accepted digit.
  ///
  /// Calls while locked, captured, full or disposed are ignored. Otherwise
  /// a digit outside 0 through 9 completes the future with a [RangeError].
  ///
  /// The first accepted digit selects [onCompleted] for the entire entry.
  /// Without a callback, the full entry remains until edited or cleared.
  /// With a callback, reaching [pinLength] locks input and wipes the buffer
  /// before handing the PIN to the callback. A listener that replaces the
  /// completion state before dispatch prevents delivery.
  ///
  /// The returned future waits for the callback and propagates its errors.
  /// Submission cleanup resets the count and releases the submission lock
  /// even on failure. Avoid logging or retaining the immutable PIN string.
  Future<void> addDigit(
    int digit, {
    FutureOr<void> Function(String)? onCompleted,
    bool scrambleAfterEveryTap = false,
  }) async {
    if (_isDisposed) return;
    if (value.isLocked || value.isScreenCaptured) return;
    if (value.enteredLength >= pinLength) return;

    if (digit < 0 || digit > 9) {
      throw RangeError.range(digit, 0, 9, 'digit');
    }

    final nextLayout =
        scrambleAfterEveryTap ? SecureShuffler().shuffleDigits() : null;
    final index = value.enteredLength;

    if (index == 0) {
      _completionCallback = onCompleted;
    }

    _pinBuffer[index] = digit;

    final callback = index + 1 == pinLength ? _completionCallback : null;

    _isSubmitting = callback != null;

    final nextState = value.copyWith(
      layout: nextLayout,
      enteredLength: index + 1,
      clearError: true,
      isLocked: _isSubmitting,
    );

    try {
      super.value = nextState;

      if (callback == null || _isDisposed) return;

      final pin = identical(value, nextState) ? _pinBuffer.join() : null;

      _wipeBuffer();

      assert(_pinBuffer.every((digit) => digit == 0));
      assert(_completionCallback == null);

      if (pin != null) await callback(pin);
    } finally {
      if (callback != null && !_isDisposed) _finishSubmission();
    }
  }

  void _finishSubmission() {
    _isSubmitting = false;

    final shouldRemainLocked = _isManuallyLocked || value.isScreenCaptured;

    if (value.isLocked == shouldRemainLocked && value.enteredLength == 0) {
      return;
    }

    _privacyRevision++;
    super.value =
        value.copyWith(isLocked: shouldRemainLocked, enteredLength: 0);
  }

  /// Overwrites and removes the last digit if input is enabled.
  ///
  /// Removing the first digit also releases the entry's completion callback.
  void backspace() {
    if (_isDisposed) return;
    if (value.isLocked || value.isScreenCaptured) return;
    if (value.enteredLength == 0) return;

    final index = value.enteredLength - 1;
    _pinBuffer[index] = 0;

    if (index == 0) {
      _privacyRevision++;
      _completionCallback = null;
    }

    assert(_pinBuffer[index] == 0, 'Removed PIN digit must be overwritten.');

    super.value = value.copyWith(enteredLength: index);
  }

  /// Clears the entry only if [callback] is identical to its first handler.
  ///
  /// This lets a departing keypad release its entry without clearing a newer
  /// entry owned by a different handler.
  void clearIfOwnedBy(FutureOr<void> Function(String) callback) {
    if (_isDisposed) return;
    if (!identical(_completionCallback, callback)) return;

    clear();
  }

  /// Overwrites the digit buffer and releases the callback, even when locked.
  ///
  /// Preserves the layout, error and locks. A submission already handed to
  /// the app continues running.
  void clear() {
    if (_isDisposed) return;

    _wipeBuffer();
    assert(
      _pinBuffer.every((digit) => digit == 0),
      'PIN buffer must be zeroed after clearing.',
    );

    if (value.enteredLength == 0) return;

    _privacyRevision++;
    super.value = value.copyWith(enteredLength: 0);
  }

  /// Rejects direct assignment with [UnsupportedError].
  ///
  /// Use controller methods to keep the visible count and digit buffer in sync.
  @override
  set value(KeypadState newValue) {
    throw UnsupportedError('Use KeypadController methods to update state.');
  }

  void _wipeBuffer() {
    _pinBuffer.fillRange(0, _pinBuffer.length, 0);
    _completionCallback = null;
  }

  /// Wipes the buffer and releases the callback and listeners.
  @override
  void dispose() {
    if (_isDisposed) return;

    _isDisposed = true;
    _captureOwners.clear();
    _wipeBuffer();
    assert(
      _pinBuffer.every((digit) => digit == 0),
      'PIN buffer must be zeroed before disposal.',
    );
    super.dispose();
  }
}

/// Private package bridge for capture ownership, not exported to consumers.
extension KeypadCaptureSession on KeypadController {
  /// Updates one widget-owned capture session without modifying other owners.
  void setSessionCapture(Object owner, bool captured,
      {bool deferNotification = false}) {
    if (_isDisposed) return;
    if (captured) {
      _captureOwners.add(owner);
    } else {
      _captureOwners.remove(owner);
    }
    _updateCapture(deferNotification: deferNotification);
  }
}
