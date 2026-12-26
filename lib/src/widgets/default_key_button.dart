import 'dart:async';

import 'package:flutter/widgets.dart';

/// Built-in digit control with optional feedback and a single semantics node.
class DefaultKeyButton extends StatefulWidget {
  /// Default foreground for light surfaces.
  static const defaultForegroundColor = Color(0xFF111827);

  /// Color of the digit label.
  final Color foregroundColor;

  /// Decimal digit displayed on the key.
  final int digit;

  /// Action for a tap or accessibility activation, or null to disable the key.
  final VoidCallback? onTap;

  /// Whether to announce a generic key label instead of the visible digit.
  final bool maskSemantics;

  /// Whether to briefly highlight the key after a tap.
  final bool enableVisualTapFeedback;

  /// Creates a key for a [digit] from 0 through 9.
  const DefaultKeyButton({
    super.key,
    required this.digit,
    required this.onTap,
    this.foregroundColor = defaultForegroundColor,
    this.maskSemantics = true,
    this.enableVisualTapFeedback = false,
  }) : assert(digit >= 0 && digit <= 9);

  @override
  State<DefaultKeyButton> createState() => _DefaultKeyButtonState();
}

class _DefaultKeyButtonState extends State<DefaultKeyButton> {
  static const _feedbackDuration = Duration(milliseconds: 120);

  bool _isHighlighted = false;
  Timer? _feedbackTimer;

  void _handleTap() {
    if (widget.onTap == null) return;

    if (widget.enableVisualTapFeedback) {
      _feedbackTimer?.cancel();

      setState(() => _isHighlighted = true);

      _feedbackTimer = Timer(_feedbackDuration, () {
        if (!mounted) return;
        setState(() => _isHighlighted = false);
      });
    }

    widget.onTap?.call();
  }

  @override
  void didUpdateWidget(covariant DefaultKeyButton oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.digit != widget.digit ||
        !widget.enableVisualTapFeedback ||
        widget.onTap == null) {
      _feedbackTimer?.cancel();
      _isHighlighted = false;
    }
  }

  @override
  void dispose() {
    _feedbackTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final label = Text('${widget.digit}',
        style: TextStyle(
          decoration: TextDecoration.none,
          color: widget.foregroundColor,
          fontSize: 22,
          fontWeight: FontWeight.w500,
        ));

    final button = GestureDetector(
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
      onTap: widget.onTap == null ? null : _handleTap,
      child: ColoredBox(
        color:
            _isHighlighted ? const Color(0x14111827) : const Color(0x00000000),
        child: Center(child: label),
      ),
    );

    return Semantics(
      container: true,
      button: true,
      enabled: widget.onTap != null,
      label: widget.maskSemantics ? 'Keypad key' : '${widget.digit}',
      excludeSemantics: true,
      onTap: widget.onTap == null ? null : _handleTap,
      child: button,
    );
  }
}
