import 'package:material_ui/material_ui.dart';
import 'package:secure_scramble_keypad/secure_scramble_keypad.dart';

class PinLoginScreen extends StatefulWidget {
  const PinLoginScreen({super.key});

  @override
  State<PinLoginScreen> createState() => _PinLoginScreenState();
}

class _PinLoginScreenState extends State<PinLoginScreen> {
  static const _demoPin = '123456';

  final _controller = KeypadController(
    pinLength: _demoPin.length,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleCompleted(String pin) {
    if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;

    if (pin != _demoPin) {
      _controller.setError('Incorrect PIN. Please try again.');
      return;
    }

    _controller.lock();
    Navigator.of(context).pop(true);
  }

  Widget _buildHeader(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      children: [
        Icon(
          Icons.lock_outline,
          size: 48,
          color: theme.colorScheme.primary,
        ),
        const SizedBox(height: 16),
        Text(
          'Welcome back',
          style: theme.textTheme.headlineSmall,
        ),
        const SizedBox(height: 8),
        Text(
          'Enter your ${_controller.pinLength}-digit PIN',
          style: theme.textTheme.bodyLarge,
        ),
        const SizedBox(height: 8),
        Text(
          'Demo PIN: $_demoPin',
          style: theme.textTheme.bodyMedium,
        ),
      ],
    );
  }

  Widget _buildError() {
    return ValueListenableBuilder<KeypadState>(
      valueListenable: _controller,
      builder: (context, state, child) {
        final error = state.errorMessage;

        return SizedBox(
          height: 48,
          child: Center(
            child: error == null
                ? const SizedBox.shrink()
                : Text(
                    error,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
          ),
        );
      },
    );
  }

  Widget _buildKeypad() {
    return SecureScrambleKeypad(
      controller: _controller,
      onCompleted: _handleCompleted,
      scrambleAfterEveryTap: true,
      enablePlatformSecurity: true,
      enableHaptics: true,
      enableVisualTapFeedback: false,
      maskSemantics: true,
      childAspectRatio: 1.4,
    );
  }

  Widget _buildPinDot(ColorScheme colors, bool filled) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Icon(
        filled ? Icons.circle : Icons.circle_outlined,
        size: 18,
        color: filled ? colors.primary : colors.outline,
      ),
    );
  }

  Widget _buildPinDots(BuildContext context, KeypadState state) {
    final colors = Theme.of(context).colorScheme;

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(
        _controller.pinLength,
        (index) => _buildPinDot(
          colors,
          index < state.enteredLength,
        ),
      ),
    );
  }

  Widget _buildPinIndicators() {
    return ValueListenableBuilder<KeypadState>(
      valueListenable: _controller,
      builder: (context, state, child) {
        if (state.isScreenCaptured) {
          return const SizedBox(height: 18);
        }

        return Semantics(
          container: true,
          excludeSemantics: true,
          label: 'PIN entry',
          value:
              '${state.enteredLength} of ${_controller.pinLength} digits entered',
          child: _buildPinDots(context, state),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('PIN login'),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 320),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildHeader(context),
                  const SizedBox(height: 24),
                  _buildPinIndicators(),
                  _buildError(),
                  _buildKeypad(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
