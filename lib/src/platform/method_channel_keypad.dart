import 'dart:async';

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
      if (expectsCaptureEvents) rethrow;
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
  Future<ScreenProtectionStatus> getScreenProtectionStatus({
    bool requireMonitoring = false,
  }) async {
    if (!expectsCaptureEvents) return ScreenProtectionStatus.unsupported;
    try {
      final status = await methodChannel.invokeMethod<Object>(
        'getScreenProtectionStatus',
        requireMonitoring,
      );
      return switch (status) {
        'operational' => ScreenProtectionStatus.operational,
        'captured' => ScreenProtectionStatus.captured,
        'windowOnly' when defaultTargetPlatform == TargetPlatform.android =>
          ScreenProtectionStatus.windowOnly,
        'inactive' => ScreenProtectionStatus.inactive,
        'pending' => ScreenProtectionStatus.pending,
        _ => ScreenProtectionStatus.unavailable,
      };
    } on MissingPluginException {
      return ScreenProtectionStatus.unavailable;
    } on PlatformException {
      return ScreenProtectionStatus.unavailable;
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
    return _onScreenCaptureChanged ??= _captureEvents();
  }

  Stream<bool> _captureEvents() {
    late final Stream<bool> stream;
    final events = eventChannel
        .receiveBroadcastStream()
        .where((dynamic event) => event is bool)
        .cast<bool>()
        .handleError(
          (Object error) {},
          test: (Object? error) => error is MissingPluginException,
        );
    stream = events.transform(StreamTransformer<bool, bool>.fromHandlers(
      handleDone: (sink) {
        // Each listener sees done. A late one must not drop a new session.
        if (identical(_onScreenCaptureChanged, stream)) {
          _onScreenCaptureChanged = null;
        }
        sink.close();
      },
    ));
    return stream;
  }
}
