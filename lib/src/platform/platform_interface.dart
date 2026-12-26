import 'package:plugin_platform_interface/plugin_platform_interface.dart';

import 'method_channel_keypad.dart';

/// Snapshot of a native protection request and its capture signal.
enum ScreenProtectionStatus {
  /// This platform has no built-in screen privacy integration.
  unsupported,

  /// The native integration failed or could not confirm protection.
  unavailable,

  /// No native protection request is active.
  inactive,

  /// Protection was requested but the host window is not ready.
  pending,

  /// Android window protection is active without a recording signal.
  windowOnly,

  /// Protection is active and the current capture reading is negative.
  operational,

  /// Protection is active and the platform reports capture.
  captured,
}

/// The platform interface for native screen-privacy protection in
/// `secure_scramble_keypad`.
///
/// Platform implementations should extend this class rather than implement it
/// so newly added methods can provide default implementations without breaking
/// existing subclasses.
abstract class SecureScrambleKeypadPlatform extends PlatformInterface {
  /// Constructs a [SecureScrambleKeypadPlatform].
  SecureScrambleKeypadPlatform() : super(token: _token);

  static final Object _token = Object();

  static SecureScrambleKeypadPlatform _instance =
      MethodChannelSecureScrambleKeypad();

  /// The default instance of [SecureScrambleKeypadPlatform] to use.
  ///
  /// Defaults to the package's method and event channel implementation.
  static SecureScrambleKeypadPlatform get instance => _instance;

  /// Sets the active platform implementation.
  ///
  /// Useful for swapping in a mock or fake implementation in widget tests.
  static set instance(SecureScrambleKeypadPlatform instance) {
    PlatformInterface.verifyToken(instance, _token);
    _instance = instance;
  }

  /// Enables native screen-privacy protection for the active window.
  ///
  /// Implementations should track nested calls with a reference counter so
  /// overlapping routes do not prematurely disable protection.
  /// The built-in adapter throws for missing Android or iOS registration.
  Future<void> enableScreenProtection() {
    throw UnimplementedError(
      'enableScreenProtection() has not been implemented.',
    );
  }

  /// Disables native screen-privacy protection when no active keypad remains.
  ///
  /// Implementations must preserve any screen protection that was already
  /// enabled by the host application prior to this plugin's first call.
  Future<void> disableScreenProtection() {
    throw UnimplementedError(
      'disableScreenProtection() has not been implemented.',
    );
  }

  /// Reads the current protection status without changing the request count.
  ///
  /// Set [requireMonitoring] after subscribing to [onScreenCaptureChanged]
  /// to require a native listener as well. The built-in adapter reports
  /// [ScreenProtectionStatus.unavailable] for missing mobile registration.
  /// Use this method to check setup even when [isScreenCaptured] is false.
  /// Existing custom platforms return null and keep using [isScreenCaptured].
  Future<ScreenProtectionStatus?> getScreenProtectionStatus({
    bool requireMonitoring = false,
  }) async =>
      null;

  /// Returns true when the platform reports active capture.
  ///
  /// A false result can include an unavailable recording signal and cannot
  /// rule out recording or screenshots. On iOS, querying before the Flutter
  /// view is attached can throw a platform exception with code
  /// `host_unavailable`. Retry after attachment.
  Future<bool> isScreenCaptured() {
    throw UnimplementedError(
      'isScreenCaptured() has not been implemented.',
    );
  }

  /// Whether the keypad should subscribe to [onScreenCaptureChanged].
  ///
  /// The default channel implementation opts in on Android and iOS. An
  /// expected stream that ends unexpectedly makes the keypad hide its grid.
  /// Returning false skips the subscription and still allows the initial
  /// [isScreenCaptured] query.
  bool get expectsCaptureEvents => true;

  /// A broadcast stream emitting `true` when screen recording or mirroring
  /// starts and `false` when it stops.
  Stream<bool> get onScreenCaptureChanged {
    throw UnimplementedError(
      'onScreenCaptureChanged has not been implemented.',
    );
  }
}
