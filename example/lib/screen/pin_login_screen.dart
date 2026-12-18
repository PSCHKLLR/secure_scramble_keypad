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
