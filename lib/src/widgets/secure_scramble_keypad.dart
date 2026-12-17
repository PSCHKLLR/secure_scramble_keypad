import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:secure_scramble_keypad/secure_scramble_keypad.dart';
import 'package:secure_scramble_keypad/src/widgets/default_key_button.dart';

typedef KeypadKeyBuilder = Widget Function(
  BuildContext context,
  int digit,
  VoidCallback onTap,
  bool isLocked,
);

typedef KeypadBackspaceBuilder = Widget Function(
  BuildContext context,
  VoidCallback? onTap,
);

class SecureScrambleKeypad extends StatefulWidget {
  final KeypadController controller;
  final double spacing;
  final double childAspectRatio;
  final bool enableVisualTapFeedback;
  final bool enableHaptics;
  final bool scrambleAfterEveryTap;
  final bool enablePlatformSecurity;
  final KeypadLifecycleClearPolicy lifecycleClearPolicy;
  final bool maskSemantics;
  final FutureOr<void> Function(String)? onCompleted;
  final WidgetBuilder? screenCapturedBuilder;
  final KeypadKeyBuilder? keyBuilder;
  final KeypadBackspaceBuilder? backspaceBuilder;
  final WidgetBuilder? leftActionBuilder;

  const SecureScrambleKeypad({
    super.key,
    required this.controller,
    this.spacing = 8,
    this.childAspectRatio = 1,
    this.enableVisualTapFeedback = false,
    this.enableHaptics = true,
    this.scrambleAfterEveryTap = false,
    this.enablePlatformSecurity = true,
    this.lifecycleClearPolicy = KeypadLifecycleClearPolicy.onBackground,
    this.maskSemantics = true,
    this.onCompleted,
    this.screenCapturedBuilder,
    this.keyBuilder,
    this.backspaceBuilder,
    this.leftActionBuilder,
  })  : assert(spacing >= 0 && spacing < double.infinity),
        assert(childAspectRatio > 0 && childAspectRatio < double.infinity);

  @override
  State<SecureScrambleKeypad> createState() => _SecureScrambleKeypadState();
}

class _SecureScrambleKeypadState extends State<SecureScrambleKeypad>
    with WidgetsBindingObserver {
  Future<void> Function(String)? _entryHandler;
  SecureScrambleKeypadPlatform? _activePlatform;
  int _protectionVersion = 0;
  int _inputVersion = 0;
  bool _captureReady = false;
  StreamSubscription<bool>? _captureSubscription;
  int _captureRevision = 0;
  bool _captureStreamFailed = false;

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
      widget.enablePlatformSecurity &&
      (_activePlatform == null || !_captureReady || _captureStreamFailed);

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
    if (!mounted || _waitingForProtection) return;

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

  Future<void> _queryCapture(
    SecureScrambleKeypadPlatform platform,
    int version,
  ) async {
    _captureReady = false;
    var revision = _captureRevision;

    bool isCurrent() =>
        mounted && version == _protectionVersion && !_captureStreamFailed;

    bool captured;

    try {
      captured = await platform.isScreenCaptured();
      if (!isCurrent()) return;

      if (revision != _captureRevision &&
          captured &&
          !widget.controller.value.isScreenCaptured) {
        revision = _captureRevision;
        captured = await platform.isScreenCaptured();
      }
    } catch (error, stack) {
      if (!isCurrent()) return;

      FlutterError.reportError(FlutterErrorDetails(
        exception: error,
        stack: stack,
        library: 'secure_scramble_keypad',
      ));
      return;
    }

    if (!isCurrent()) return;

    if (revision == _captureRevision || captured) {
      widget.controller.handleScreenCaptureChanged(captured);
    }

    setState(() {
      _captureReady = true;
    });
  }

  void _handleCaptureEvent(bool captured) {
    if (!mounted || _activePlatform == null) return;
    if (_captureStreamFailed) return;

    _captureRevision++;

    widget.controller.handleScreenCaptureChanged(captured);
  }

  void _handleCaptureError(Object error, StackTrace stack) {
    if (!mounted || _activePlatform == null || _captureStreamFailed) return;

    _captureRevision++;

    setState(() {
      _captureStreamFailed = true;
      _inputVersion++;
    });

    widget.controller.clear();

    FlutterError.reportError(FlutterErrorDetails(
      exception: error,
      stack: stack,
      library: 'secure_scramble_keypad',
    ));
  }

  void _subscribeToCapture(SecureScrambleKeypadPlatform platform) {
    if (!platform.expectsCaptureEvents) return;
    try {
      _captureSubscription = platform.onScreenCaptureChanged.listen(
        _handleCaptureEvent,
        onError: _handleCaptureError,
        onDone: () => _handleCaptureError(
          StateError('Capture monitoring ended unexpectedly.'),
          StackTrace.current,
        ),
      );
    } catch (error, stack) {
      _handleCaptureError(error, stack);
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
      FlutterError.reportError(FlutterErrorDetails(
        exception: error,
        stack: stack,
        library: 'secure_scramble_keypad',
      ));
      return;
    }

    if (!mounted || version != _protectionVersion) {
      await _disabledProtection(platform);
      return;
    }

    _activePlatform = platform;

    _subscribeToCapture(platform);

    await _queryCapture(platform, version);
  }

  Future<void> _cancelCaptureSubscription() async {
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
    _captureReady = false;
    _captureStreamFailed = false;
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
      enableVisualTapFeedback: widget.enableVisualTapFeedback,
    );
  }

  Widget _buildDefaultBackspace(VoidCallback? onTap) {
    final disabled = onTap == null;

    final label = Text(
      '\u232B',
      style: TextStyle(
        decoration: TextDecoration.none,
        color: disabled ? const Color(0xFF9CA3AF) : const Color(0xFF111827),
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
      if (!mounted || _waitingForProtection) return;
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

    return Semantics(
      container: true,
      button: true,
      enabled: !disabled,
      label: 'Backspace',
      excludeSemantics: true,
      onTap: onTap,
      child: child,
    );
  }

  List<Widget> _buildKeys(List<int> layout) {
    return [
      for (final digit in layout.take(9)) _buildDigit(digit),
      widget.leftActionBuilder?.call(context) ?? const SizedBox.shrink(),
      _buildDigit(layout.last),
      _buildBackspace()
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
      physics: const NeverScrollableScrollPhysics(),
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

    if (oldWidget.enablePlatformSecurity != widget.enablePlatformSecurity) {
      _updateProtection(widget.enablePlatformSecurity);
    } else if (oldWidget.controller != widget.controller &&
        _activePlatform != null) {
      final version = ++_protectionVersion;

      unawaited(_queryCapture(_activePlatform!, version));
    }

    if (oldWidget.controller != widget.controller ||
        oldWidget.onCompleted != widget.onCompleted) {
      _inputVersion++;
      _releaseEntry(oldWidget.controller);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _updateProtection(false);
    _releaseEntry(widget.controller);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_waitingForProtection) return const SizedBox.shrink();

    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, child) {
        final state = widget.controller.value;

        return state.isScreenCaptured
            ? _buildCaptureShield(context)
            : _buildGrid(state.layout);
      },
    );
  }
}
