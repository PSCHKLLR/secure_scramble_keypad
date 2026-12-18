import 'package:material_ui/material_ui.dart';
import 'package:secure_scramble_keypad_example/widgets/demo_pin_entry.dart';

class PinLoginScreen extends StatelessWidget {
  const PinLoginScreen({super.key});

  Widget _buildContent(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: DemoPinEntry(
        title: 'Welcome back',
        onVerified: () => Navigator.of(context).pop(true),
      ),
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
          child: _buildContent(context),
        ),
      ),
    );
  }
}
