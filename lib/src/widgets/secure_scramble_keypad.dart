import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:secure_scramble_keypad/src/controller/keypad_controller.dart';
import 'package:secure_scramble_keypad/src/widgets/default_key_button.dart';

class SecureScrambleKeypad extends StatefulWidget {
  final KeypadController controller;
  final double spacing;
  final double childAspectRatio;
  final bool enableVisualTapFeedback;
  final bool maskSemantics;
  final FutureOr<void> Function(String)? onCompleted;

  const SecureScrambleKeypad({
    super.key,
    required this.controller,
    this.spacing = 8,
    this.childAspectRatio = 1,
    this.enableVisualTapFeedback = false,
    this.maskSemantics = true,
    this.onCompleted,
  })  : assert(spacing >= 0 && spacing < double.infinity),
        assert(childAspectRatio > 0 && childAspectRatio < double.infinity);

  @override
  State<SecureScrambleKeypad> createState() => _SecureScrambleKeypadState();
}

class _SecureScrambleKeypadState extends State<SecureScrambleKeypad> {
  Future<void> _handleDigit(int digit) async {
    final controller = widget.controller;
    final callback = widget.onCompleted;

    if (callback == null) return;

    bool isCurrent() =>
        mounted &&
        widget.controller == controller &&
        widget.onCompleted == callback;

    await controller.addDigit(digit, onCompleted: (pin) async {
      if (!isCurrent()) return;

      try {
        await callback(pin);
      } on Exception {
        if (isCurrent()) controller.setError('Unable to verify PIN');
      }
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

  List<Widget> _buildKeys(List<int> layout) {
    return [
      for (final digit in layout.take(9)) _buildDigit(digit),
      const SizedBox.shrink(),
      _buildDigit(layout.last),
      const SizedBox.shrink(),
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
