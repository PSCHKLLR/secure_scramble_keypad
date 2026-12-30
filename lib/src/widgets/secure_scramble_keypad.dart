import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:secure_scramble_keypad/secure_scramble_keypad.dart';
import 'package:secure_scramble_keypad/src/controller/keypad_controller.dart'
    show KeypadCaptureSession;
import 'package:secure_scramble_keypad/src/widgets/default_key_button.dart';

/// Builds a key for the displayed digit.
///
/// Use the current onTap callback on every rebuild. Set the control's tap
/// handler to null when isLocked is true, including when the keypad has no
/// completion handler. Calling the controller directly bypasses widget guards.
typedef KeypadKeyBuilder = Widget Function(
  BuildContext context,
  int digit,
  VoidCallback onTap,
  bool isLocked,
);

/// Builds the delete key using the supplied nullable tap callback.
///
/// Pass the callback through unchanged. It is null when the entry is empty
/// or input is disabled. The keypad supplies the spoken delete label.
typedef KeypadBackspaceBuilder = Widget Function(
  BuildContext context,
  VoidCallback? onTap,
);

/// Builds an accessible replacement for the keypad when protection fails.
///
/// Display a generic message and connect an action to [retry]. The callback
/// starts a fresh check and ignores repeated calls for the same failure.
typedef KeypadProtectionErrorBuilder = Widget Function(
  BuildContext context,
  VoidCallback retry,
);

/// A three-column PIN keypad with shuffled digits and optional native protection.
///
/// Keep [controller] and [onCompleted] stable across rebuilds. Replacing either
/// or removing the keypad schedules cleanup of its partial entry. Listen to
/// [KeypadController.value] to draw a separate masked indicator or error label.
///
/// The app verifies the PIN. The keypad handles input, lifecycle changes and
/// capture signals. See [enablePlatformSecurity] for platform limits.
class SecureScrambleKeypad extends StatefulWidget {
  /// Controller owned by the caller. Dispose it when its owner is removed.
  final KeypadController controller;

  /// Horizontal and vertical gap in logical pixels. Defaults to 8.
  ///
  /// Must be finite and nonnegative.
  final double spacing;

  /// Cell width divided by height. Defaults to 1 for square cells.
  ///
  /// Must be finite and positive. Larger values make cells shorter.
  final double childAspectRatio;

  /// Color of built-in digits and enabled Backspace on the host surface.
  ///
  /// Defaults to dark ink for light backgrounds. Custom builders style
  /// their own labels. Disabled Backspace retains its muted color.
  final Color keyForegroundColor;

  /// Whether built-in digit keys briefly highlight after a tap.
  ///
  /// Defaults to false. Custom keys provide their own visual feedback.
  final bool enableVisualTapFeedback;

  /// Whether to request a light impact when a digit or deletion changes state.
  ///
  /// Defaults to true. Missing haptic support does not interrupt entry.
  final bool enableHaptics;

  /// Whether each accepted digit triggers a fresh shuffle. Defaults to false.
  ///
  /// Backspace preserves the layout.
  final bool scrambleAfterEveryTap;

  /// Whether to request native protection and monitor capture. Defaults to true.
  ///
  /// The grid stays hidden during setup and the initial capture query.
  /// Missing mobile registration or an unconfirmed window shows recovery.
  /// Android window protection can operate without a recording callback.
  /// Setup, query or monitoring failures show [protectionErrorBuilder] or
  /// the default recovery message and Retry button instead of the grid.
  /// An active capture signal replaces it with [screenCapturedBuilder] or the
  /// built-in message.
  ///
  /// Android requests window protection. Recording signals require Android 15
  /// or later. iOS provides app-switcher blur and reactive capture detection.
  /// iOS screenshots remain possible. Unsupported platforms can return an
  /// uncaptured state without providing protection.
  ///
  /// If this keypad has detected active capture, disabling protection waits
  /// for the stream to confirm capture has ended, even if the controller
  /// changes. If monitoring fails, enable protection again for a fresh check.
  /// Disabling this option leaves [lifecycleClearPolicy] in effect.
  final bool enablePlatformSecurity;

  /// When lifecycle changes clear the entry.
  ///
  /// Defaults to [KeypadLifecycleClearPolicy.onBackground]. Capture still
  /// clears the entry under every policy.
  final KeypadLifecycleClearPolicy lifecycleClearPolicy;

  /// Whether to replace digit semantics with the generic label "Keypad key".
  ///
  /// Defaults to true, so screen readers cannot distinguish digits by label.
  /// When false, built-in keys announce their digits and custom keys supply
  /// their own semantics. The visible digits remain unchanged.
  final bool maskSemantics;

  /// Verifies a completed PIN while input is locked.
  ///
  /// A null handler disables digits and backspace. Use a stable method or
  /// callback to preserve a partial entry across rebuilds. If the current
  /// handler throws an [Exception], the controller reports "Unable to verify
  /// PIN". Use [KeypadController.setError] for an expected rejection.
  ///
  /// The PIN is an immutable string. Avoid logging or storing it.
  final FutureOr<void> Function(String)? onCompleted;

  /// Builds a replacement for the entire grid while capture is reported.
  ///
  /// Defaults to a warning message. Keep sensitive content out of this widget.
  final WidgetBuilder? screenCapturedBuilder;

  /// Replaces the default protection failure message and Retry button.
  ///
  /// Receives a retry callback without platform errors or entry data. The
  /// keypad wraps the result in a live region. Keep the message accessible.
  final KeypadProtectionErrorBuilder? protectionErrorBuilder;

  /// Builds each digit key. Omit to use the built-in buttons.
  ///
  /// Use the supplied callback to preserve input checks and haptics. See
  /// [maskSemantics] for how the keypad handles custom accessibility labels.
  final KeypadKeyBuilder? keyBuilder;

  /// Builds the trailing control in the bottom row. Defaults to a backspace symbol.
  final KeypadBackspaceBuilder? backspaceBuilder;

  /// Spoken label for the built-in or custom delete button.
  ///
  /// Defaults to "Backspace". Pass a localized action name from the host app.
  /// The keypad excludes child semantics so the action is announced once.
  final String backspaceSemanticsLabel;

  /// Builds the optional leading action in the bottom row. Empty by default.
  ///
  /// The app controls whether this action is enabled. Check the controller
  /// state before allowing an action such as [KeypadController.clear].
  final WidgetBuilder? leftActionBuilder;

  /// Creates a keypad bound to [controller].
  ///
  /// Supply [onCompleted] to enable entry and give the grid a bounded width.
  const SecureScrambleKeypad({
    super.key,
    required this.controller,
    this.spacing = 8,
    this.childAspectRatio = 1,
    this.keyForegroundColor = DefaultKeyButton.defaultForegroundColor,
    this.enableVisualTapFeedback = false,
    this.enableHaptics = true,
    this.scrambleAfterEveryTap = false,
    this.enablePlatformSecurity = true,
    this.lifecycleClearPolicy = KeypadLifecycleClearPolicy.onBackground,
    this.maskSemantics = true,
    this.onCompleted,
    this.screenCapturedBuilder,
    this.protectionErrorBuilder,
    this.keyBuilder,
    this.backspaceBuilder,
    this.backspaceSemanticsLabel = 'Backspace',
    this.leftActionBuilder,
  })  : assert(spacing >= 0 && spacing < double.infinity),
        assert(childAspectRatio > 0 && childAspectRatio < double.infinity);

  @override
  State<SecureScrambleKeypad> createState() => _SecureScrambleKeypadState();
}

enum _ProtectionState { loading, ready, unavailable }

class _SecureScrambleKeypadState extends State<SecureScrambleKeypad>
    with WidgetsBindingObserver {
  Future<void> Function(String)? _entryHandler;
  SecureScrambleKeypadPlatform? _activePlatform;
  int _protectionVersion = 0;
  int _inputVersion = 0;
  _ProtectionState _protection = _ProtectionState.loading;
  StreamSubscription<bool>? _captureSubscription;
  int _captureRevision = 0;
  bool _reportedCapture = false;
  final _captureOwner = Object();
  int _subscriptionVersion = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _updateProtection(widget.enablePlatformSecurity);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    widget.controller.handleAppLifecycleChanged(
      state,
      policy: widget.lifecycleClearPolicy,
    );
  }

  bool get _waitingForProtection =>
      widget.enablePlatformSecurity && _protection != _ProtectionState.ready;

  Future<void> _playHaptic() async {
    try {
      await HapticFeedback.lightImpact();
    } on MissingPluginException {
      // Haptic feedback is unavailable on this platform.
    } on PlatformException {
      // Optional feedback must not interrupt PIN entry.
    }
  }

  void _playHapticIfChanged(
    KeypadController controller,
    KeypadState before,
  ) {
    if (!mounted || !widget.enableHaptics) return;
    if (identical(before, controller.value)) return;

    unawaited(_playHaptic());
  }

  Future<void> _handleDigit(int digit) async {
    if (!mounted || _waitingForProtection || _reportedCapture) return;

    final controller = widget.controller;
    final callback = widget.onCompleted;

    if (callback == null) return;

    late final Future<void> Function(String) submit;

    bool isCurrent() =>
        mounted &&
        widget.controller == controller &&
        widget.onCompleted == callback &&
        identical(_entryHandler, submit);

    submit = (pin) async {
      if (!isCurrent()) return;

      try {
        await callback(pin);
      } on Exception {
        if (isCurrent()) {
          controller.setError('Unable to verify PIN');
        }
      }
    };

    if (controller.value.enteredLength == 0 &&
        !controller.value.isLocked &&
        !controller.value.isScreenCaptured) {
      _entryHandler = submit;
    }

    final before = controller.value;

    final operation = controller.addDigit(
      digit,
      onCompleted: submit,
      scrambleAfterEveryTap: widget.scrambleAfterEveryTap,
    );

    _playHapticIfChanged(controller, before);

    await operation;
  }

  Future<bool> _readCapture(
    SecureScrambleKeypadPlatform platform,
    int version,
  ) async {
    final status = await platform.getScreenProtectionStatus(
      requireMonitoring: platform.expectsCaptureEvents,
    );
    if (status == ScreenProtectionStatus.inactive &&
        mounted &&
        version == _protectionVersion) {
      // The native side has no request to retain or release. Retry must enable.
      _activePlatform = null;
    }
    return switch (status) {
      null => platform.isScreenCaptured(),
      ScreenProtectionStatus.captured => true,
      ScreenProtectionStatus.operational ||
      ScreenProtectionStatus.windowOnly ||
      ScreenProtectionStatus.unsupported =>
        false,
      ScreenProtectionStatus.inactive ||
      ScreenProtectionStatus.pending ||
      ScreenProtectionStatus.unavailable =>
        throw StateError('Native protection is ${status.name}.'),
    };
  }

  Future<void> _queryCapture(
    SecureScrambleKeypadPlatform platform,
    int version,
  ) async {
    _protection = _ProtectionState.loading;
    var revision = _captureRevision;

    bool isCurrent() =>
        mounted &&
        version == _protectionVersion &&
        _protection != _ProtectionState.unavailable;

    bool captured;

    try {
      captured = await _readCapture(platform, version);
      if (!isCurrent()) return;

      if (revision != _captureRevision && captured && !_reportedCapture) {
        revision = _captureRevision;
        captured = await _readCapture(platform, version);
      }
    } catch (error, stack) {
      if (isCurrent()) _protectionFailed(error, stack);
      return;
    }

    if (!isCurrent()) return;

    if (revision == _captureRevision || captured) {
      _reportCapture(captured);
    }

    setState(() {
      _protection = _ProtectionState.ready;
    });
  }

  void _reportCapture(bool captured) {
    _reportedCapture = captured;
    widget.controller.setSessionCapture(_captureOwner, captured);
  }

  void _handleCaptureEvent(bool captured) {
    if (!mounted || _activePlatform == null) return;
    if (_protection == _ProtectionState.unavailable) return;

    _captureRevision++;
    _reportCapture(captured);
    if (!captured && !widget.enablePlatformSecurity) {
      _updateProtection(false);
    }
  }

  void _protectionFailed(Object error, StackTrace stack) {
    if (!mounted || _protection == _ProtectionState.unavailable) return;

    setState(() {
      _protection = _ProtectionState.unavailable;
      _inputVersion++;
    });

    unawaited(_cancelCaptureSubscription());
    widget.controller.clear();

    FlutterError.reportError(FlutterErrorDetails(
      exception: error,
      stack: stack,
      library: 'secure_scramble_keypad',
    ));
  }

  void _retryProtection(int version) {
    if (!mounted ||
        version != _protectionVersion ||
        _protection != _ProtectionState.unavailable) {
      return;
    }

    setState(() {
      _protection = _ProtectionState.loading;
      _protectionVersion++;
    });

    // Retain a successful native enable across query and stream retries.
    final platform = _activePlatform;
    if (platform == null) {
      unawaited(_enableProtection(_protectionVersion));
    } else {
      _startMonitoring(platform, _protectionVersion);
    }
  }

  void _startMonitoring(SecureScrambleKeypadPlatform platform, int version) {
    _subscribeToCapture(platform);
    if (_protection != _ProtectionState.unavailable) {
      unawaited(_queryCapture(platform, version));
    }
  }

  void _subscribeToCapture(SecureScrambleKeypadPlatform platform) {
    if (!platform.expectsCaptureEvents) return;
    final version = ++_subscriptionVersion;
    bool isCurrent() => version == _subscriptionVersion;

    try {
      _captureSubscription = platform.onScreenCaptureChanged.listen(
        (captured) {
          if (isCurrent()) _handleCaptureEvent(captured);
        },
        onError: (Object error, StackTrace stack) {
          if (isCurrent()) _protectionFailed(error, stack);
        },
        onDone: () {
          if (isCurrent()) {
            _protectionFailed(
              StateError('Capture monitoring ended unexpectedly.'),
              StackTrace.current,
            );
          }
        },
      );
    } catch (error, stack) {
      _protectionFailed(error, stack);
    }
  }

  Future<void> _disabledProtection(
    SecureScrambleKeypadPlatform platform,
  ) async {
    try {
      await platform.disableScreenProtection();
    } catch (error, stack) {
      FlutterError.reportError(FlutterErrorDetails(
        exception: error,
        stack: stack,
        library: 'secure_scramble_keypad',
      ));
    }
  }

  Future<void> _enableProtection(int version) async {
    final platform = SecureScrambleKeypadPlatform.instance;

    try {
      await platform.enableScreenProtection();
    } catch (error, stack) {
      if (version == _protectionVersion) _protectionFailed(error, stack);
      return;
    }

    if (!mounted || version != _protectionVersion) {
      await _disabledProtection(platform);
      return;
    }

    _activePlatform = platform;
    _startMonitoring(platform, version);
  }

  Future<void> _cancelCaptureSubscription() async {
    _subscriptionVersion++;
    final subscription = _captureSubscription;
    _captureSubscription = null;

    if (subscription == null) return;
    try {
      await subscription.cancel();
    } catch (error, stack) {
      FlutterError.reportError(FlutterErrorDetails(
        exception: error,
        stack: stack,
        library: 'secure_scramble_keypad',
      ));
    }
  }

  void _updateProtection(bool enabled) {
    final version = ++_protectionVersion;
    final previous = _activePlatform;

    _activePlatform = null;
    _protection = _ProtectionState.loading;
    unawaited(_cancelCaptureSubscription());

    if (previous != null) unawaited(_disabledProtection(previous));

    if (enabled) unawaited(_enableProtection(version));
  }

  void _releaseEntry(KeypadController controller) {
    final handler = _entryHandler;
    _entryHandler = null;

    if (handler == null) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      controller.clearIfOwnedBy(handler);
    });
  }

  Widget _buildDigit(int digit) {
    final state = widget.controller.value;

    final disabled =
        state.isLocked || state.isScreenCaptured || widget.onCompleted == null;
    final version = _inputVersion;
    final privacyRevision = widget.controller.privacyRevision;

    void onTap() {
      if (!mounted || disabled) return;
      if (version != _inputVersion) return;
      if (privacyRevision != widget.controller.privacyRevision) return;

      _handleDigit(digit);
    }

    final builder = widget.keyBuilder;

    if (builder != null) {
      final child = builder(context, digit, onTap, disabled);

      if (!widget.maskSemantics) return child;

      return Semantics(
        container: true,
        button: true,
        enabled: !disabled,
        label: 'Keypad key',
        excludeSemantics: true,
        onTap: disabled ? null : onTap,
        child: child,
      );
    }

    return DefaultKeyButton(
      digit: digit,
      onTap: disabled ? null : onTap,
      maskSemantics: widget.maskSemantics,
      foregroundColor: widget.keyForegroundColor,
      enableVisualTapFeedback: widget.enableVisualTapFeedback,
    );
  }

  Widget _buildDefaultBackspace(VoidCallback? onTap) {
    final disabled = onTap == null;

    final label = Text(
      '\u232B',
      style: TextStyle(
        decoration: TextDecoration.none,
        color: disabled ? const Color(0xFF9CA3AF) : widget.keyForegroundColor,
        fontSize: 24,
        fontWeight: FontWeight.w500,
      ),
    );

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
      onTap: onTap,
      child: Center(
        child: label,
      ),
    );
  }

  Widget _buildBackspace() {
    final state = widget.controller.value;

    final disabled = state.enteredLength == 0 ||
        state.isLocked ||
        state.isScreenCaptured ||
        widget.onCompleted == null;

    final version = _inputVersion;
    final privacyRevision = widget.controller.privacyRevision;

    void handleBackspace() {
      if (!mounted || _waitingForProtection || _reportedCapture) return;
      if (version != _inputVersion) return;
      if (privacyRevision != widget.controller.privacyRevision) return;

      final controller = widget.controller;
      final before = controller.value;

      controller.backspace();

      _playHapticIfChanged(controller, before);
    }

    final VoidCallback? onTap = disabled ? null : handleBackspace;

    final builder = widget.backspaceBuilder;

    final child =
        builder?.call(context, onTap) ?? _buildDefaultBackspace(onTap);

    final button = Semantics(
      container: true,
      button: true,
      enabled: !disabled,
      label: widget.backspaceSemanticsLabel,
      excludeSemantics: true,
      onTap: onTap,
      child: child,
    );
    return builder == null
        ? BuiltInKeyFocus(onActivate: onTap, child: button)
        : button;
  }

  List<Widget> _buildKeys(List<int> layout) {
    // Dispose the gesture recognizer when its entry or cell changes. A
    // recognizer reused across a rebuild would dispatch to the new callback.
    Widget cell(int index, Widget child) => KeyedSubtree(
          key: ValueKey((
            _inputVersion,
            widget.controller.privacyRevision,
            index,
            index < layout.length ? layout[index] : null
          )),
          child: child,
        );

    return [
      for (var i = 0; i < 9; i++) cell(i, _buildDigit(layout[i])),
      widget.leftActionBuilder?.call(context) ?? const SizedBox.shrink(),
      cell(9, _buildDigit(layout.last)),
      cell(10, _buildBackspace()),
    ];
  }

  Widget _buildDefaultCaptureShield() {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Text(
          'Screen capture detected. Keypad hidden for your security.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Color(0xFF111827),
            fontSize: 16,
            fontWeight: FontWeight.w500,
            decoration: TextDecoration.none,
          ),
        ),
      ),
    );
  }

  Widget _buildCaptureShield(BuildContext context) {
    final builder = widget.screenCapturedBuilder;

    return Semantics(
      liveRegion: true,
      child: builder?.call(context) ?? _buildDefaultCaptureShield(),
    );
  }

  Widget _buildGrid(List<int> layout) {
    return GridView.count(
      crossAxisCount: 3,
      shrinkWrap: true,
      primary: false,
      padding: EdgeInsets.zero,
      mainAxisSpacing: widget.spacing,
      crossAxisSpacing: widget.spacing,
      childAspectRatio: widget.childAspectRatio,
      children: _buildKeys(layout),
    );
  }

  @override
  void didUpdateWidget(covariant SecureScrambleKeypad oldWidget) {
    super.didUpdateWidget(oldWidget);

    final changedController = oldWidget.controller != widget.controller;
    if (changedController || oldWidget.onCompleted != widget.onCompleted) {
      _inputVersion++;
      _releaseEntry(oldWidget.controller);
    }

    if (changedController && _reportedCapture) {
      // The session belongs to this mounted widget, not to a controller.
      // Lock and wipe the replacement before the old controller is released.
      widget.controller
          .setSessionCapture(_captureOwner, true, deferNotification: true);
      oldWidget.controller
          .setSessionCapture(_captureOwner, false, deferNotification: true);
    }

    if (oldWidget.enablePlatformSecurity != widget.enablePlatformSecurity) {
      if (!widget.enablePlatformSecurity && _reportedCapture) {
        // Even if monitoring failed, retain the last confirmed capture and
        // native request. Only a new negative reading or disposal releases it.
        _protectionVersion++;
      } else if (widget.enablePlatformSecurity &&
          _reportedCapture &&
          _activePlatform != null) {
        final version = ++_protectionVersion;
        final platform = _activePlatform!;
        if (_protection == _ProtectionState.unavailable) {
          _protection = _ProtectionState.loading;
          _startMonitoring(platform, version);
        } else {
          unawaited(_queryCapture(platform, version));
        }
      } else {
        _updateProtection(widget.enablePlatformSecurity);
      }
    } else if (changedController && widget.enablePlatformSecurity) {
      if (_protection == _ProtectionState.unavailable) {
        _protectionVersion++;
      } else if (_activePlatform != null) {
        final version = ++_protectionVersion;
        unawaited(_queryCapture(_activePlatform!, version));
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _updateProtection(false);
    widget.controller
        .setSessionCapture(_captureOwner, false, deferNotification: true);
    _releaseEntry(widget.controller);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_waitingForProtection) {
      if (_protection == _ProtectionState.loading) {
        return const SizedBox.shrink();
      }

      final version = _protectionVersion;
      void retry() => _retryProtection(version);
      final builder = widget.protectionErrorBuilder;
      if (builder == null) return _ProtectionError(retry: retry);
      return Semantics(
        container: true,
        liveRegion: true,
        child: builder(context, retry),
      );
    }

    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, child) {
        final state = widget.controller.value;

        return _reportedCapture || state.isScreenCaptured
            ? _buildCaptureShield(context)
            : _buildGrid(state.layout);
      },
    );
  }
}

class _ProtectionError extends StatelessWidget {
  const _ProtectionError({required this.retry});

  final VoidCallback retry;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: const Color(0xFFFFFFFF),
      child: SingleChildScrollView(
        primary: false,
        padding: const EdgeInsets.all(16),
        child: DefaultTextStyle(
          style: const TextStyle(color: Color(0xFF111827), fontSize: 16),
          textAlign: TextAlign.center,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Semantics(
                container: true,
                liveRegion: true,
                child: const Text('Keypad protection unavailable.'),
              ),
              const SizedBox(height: 12),
              FocusableActionDetector(
                shortcuts: const {
                  SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
                  SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
                },
                actions: {
                  ActivateIntent: CallbackAction<ActivateIntent>(
                    onInvoke: (_) => retry(),
                  ),
                },
                child: Builder(builder: (context) {
                  return Semantics(
                    container: true,
                    button: true,
                    child: GestureDetector(
                      onTap: retry,
                      child: ColoredBox(
                        color: Focus.of(context).hasFocus
                            ? const Color(0xFF1D4ED8)
                            : const Color(0xFF111827),
                        child: const Padding(
                          padding: EdgeInsets.symmetric(
                              vertical: 16, horizontal: 24),
                          child: Text('Retry',
                              style: TextStyle(color: Color(0xFFFFFFFF))),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
