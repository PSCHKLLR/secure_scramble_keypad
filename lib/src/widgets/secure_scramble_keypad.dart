import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:secure_scramble_keypad/secure_scramble_keypad.dart';
import 'package:secure_scramble_keypad/src/widgets/default_key_button.dart';

class SecureScrambleKeypad extends StatefulWidget {
  final KeypadController controller;
  final double spacing;
  final double childAspectRatio;
  final bool enableVisualTapFeedback;
  final bool scrambleAfterEveryTap;
  final KeypadLifecycleClearPolicy lifecycleClearPolicy;
  final bool maskSemantics;
  final FutureOr<void> Function(String)? onCompleted;

  const SecureScrambleKeypad({
    super.key,
    required this.controller,
    this.spacing = 8,
    this.childAspectRatio = 1,
    this.enableVisualTapFeedback = false,
    this.scrambleAfterEveryTap = false,
    this.lifecycleClearPolicy = KeypadLifecycleClearPolicy.onBackground,
    this.maskSemantics = true,
    this.onCompleted,
  })  : assert(spacing >= 0 && spacing < double.infinity),
        assert(childAspectRatio > 0 && childAspectRatio < double.infinity);

  @override
  State<SecureScrambleKeypad> createState() => _SecureScrambleKeypadState();
}

class _SecureScrambleKeypadState extends State<SecureScrambleKeypad>
    with WidgetsBindingObserver {
  Future<void> Function(String)? _entryHandler;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    widget.controller.handleAppLifecycleChanged(
      state,
      policy: widget.lifecycleClearPolicy,
    );
  }

  Future<void> _handleDigit(int digit) async {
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

    await controller.addDigit(
      digit,
      onCompleted: submit,
      scrambleAfterEveryTap: widget.scrambleAfterEveryTap,
    );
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

    return DefaultKeyButton(
      digit: digit,
      onTap: disabled ? null : () => _handleDigit(digit),
      maskSemantics: widget.maskSemantics,
      enableVisualTapFeedback: widget.enableVisualTapFeedback,
    );
  }

  Widget _buildBackspace() {
    final state = widget.controller.value;

    final disabled = state.enteredLength == 0 ||
        state.isLocked ||
        state.isScreenCaptured ||
        widget.onCompleted == null;

    final VoidCallback? onTap = disabled ? null : widget.controller.backspace;

    final label = Text(
      '\u232B',
      style: TextStyle(
        decoration: TextDecoration.none,
        color: disabled ? const Color(0xFF9CA3AF) : const Color(0xFF111827),
        fontSize: 24,
        fontWeight: FontWeight.w500,
      ),
    );

    return Semantics(
      container: true,
      button: true,
      enabled: !disabled,
      label: 'Backspace',
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onTap: onTap,
        child: Center(
          child: label,
        ),
      ),
    );
  }

  List<Widget> _buildKeys(List<int> layout) {
    return [
      for (final digit in layout.take(9)) _buildDigit(digit),
      const SizedBox.shrink(),
      _buildDigit(layout.last),
      _buildBackspace()
    ];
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

    if (oldWidget.controller != widget.controller ||
        oldWidget.onCompleted != widget.onCompleted) {
      _releaseEntry(oldWidget.controller);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _releaseEntry(widget.controller);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, child) {
        final state = widget.controller.value;

        return state.isScreenCaptured
            ? const SizedBox.shrink()
            : _buildGrid(state.layout);
      },
    );
  }
}
