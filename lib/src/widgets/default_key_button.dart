import 'package:flutter/widgets.dart';

class DefaultKeyButton extends StatelessWidget {
  final int digit;
  final VoidCallback? onTap;
  final bool maskSemantics;

  const DefaultKeyButton(
      {super.key,
      required this.digit,
      required this.onTap,
      this.maskSemantics = true})
      : assert(digit >= 0 && digit <= 9);

  @override
  Widget build(BuildContext context) {
    final label = Text('$digit',
        style: const TextStyle(
            decoration: TextDecoration.none,
            color: Color(0xFF111827),
            fontSize: 22,
            fontWeight: FontWeight.w500));

    final button = GestureDetector(
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
      onTap: onTap,
      child: Center(
        child: label,
      ),
    );

    return Semantics(
      container: true,
      button: true,
      enabled: onTap != null,
      label: maskSemantics ? 'Keypad key' : '$digit',
      excludeSemantics: true,
      onTap: onTap,
      child: button,
    );
  }
}
