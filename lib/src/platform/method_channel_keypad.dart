import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'platform_interface.dart';

/// Default [SecureScrambleKeypadPlatform] implementation backed by
/// [MethodChannel] and [EventChannel].
class MethodChannelSecureScrambleKeypad extends SecureScrambleKeypadPlatform {
  /// The method channel name used for imperative native commands.
  static const String methodChannelName = 'secure_scramble_keypad/methods';

  /// The event channel name used for screen-capture state updates.
  static const String eventChannelName = 'secure_scramble_keypad/events';

  /// The method channel exposed for unit testing.
  @visibleForTesting
  final MethodChannel methodChannel = const MethodChannel(methodChannelName);

  /// The event channel exposed for unit testing.
  @visibleForTesting
  final EventChannel eventChannel = const EventChannel(eventChannelName);

  Stream<bool>? _onScreenCaptureChanged;

  @override
  bool get expectsCaptureEvents {
    if (kIsWeb) return false;
    return defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS;
  }

  @override
  Future<void> enableScreenProtection() async {
    try {
      await methodChannel.invokeMethod<void>('enableScreenProtection');
    } on MissingPluginException {
      // Gracefully no-op on unsupported platforms (e.g., web, desktop, tests).
    }
  }

  @override
  Future<void> disableScreenProtection() async {
    try {
      await methodChannel.invokeMethod<void>('disableScreenProtection');
    } on MissingPluginException {
      // Gracefully no-op on unsupported platforms.
    }
  }

  @override
  Future<bool> isScreenCaptured() async {
    try {
      final result = await methodChannel.invokeMethod<bool>('isScreenCaptured');
      return result ?? false;
    } on MissingPluginException {
      return false;
    }
  }

  @override
  Stream<bool> get onScreenCaptureChanged {
    if (!expectsCaptureEvents) return const Stream<bool>.empty();
    return _onScreenCaptureChanged ??= eventChannel
        .receiveBroadcastStream()
        .where((dynamic event) => event is bool)
        .cast<bool>()
        .handleError(
          (Object error) {},
          test: (Object? error) => error is MissingPluginException,
        );
  }
}
