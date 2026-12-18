import 'package:material_ui/material_ui.dart';
import 'package:secure_scramble_keypad_example/screen/capture_diagnostics_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  void _openDiagnostics(BuildContext context) {
    Navigator.of(context).push<void>(MaterialPageRoute<void>(
      builder: (_) => const CaptureDiagnosticsScreen(),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Secure Scramble Keypad'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Developer tools',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(
            height: 12,
          ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.security),
              title: const Text('Capture diagnostics'),
              subtitle: const Text(
                'Inspect screen capture events and queries.',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _openDiagnostics(context),
            ),
          )
        ],
      ),
    );
  }
}
