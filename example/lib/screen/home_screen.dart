import 'package:material_ui/material_ui.dart';
import 'package:secure_scramble_keypad_example/screen/capture_diagnostics_screen.dart';
import 'package:secure_scramble_keypad_example/screen/pin_login_screen.dart';
import 'package:secure_scramble_keypad_example/screen/transaction_approval_sheet.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _announceDigits = false;

  void _openDiagnostics(BuildContext context) {
    Navigator.of(context).push<void>(MaterialPageRoute<void>(
      builder: (_) => const CaptureDiagnosticsScreen(),
    ));
  }

  Future<void> _openPinLogin(BuildContext context) async {
    final success = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => PinLoginScreen(announceDigits: _announceDigits),
      ),
    );

    if (!context.mounted || success != true) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Demo login successful'),
      ),
    );
  }

  Future<void> _openTransactionApproval(BuildContext context) async {
    final approved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => TransactionApprovalSheet(announceDigits: _announceDigits),
    );

    if (!context.mounted || approved != true) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Demo transaction approved')),
    );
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
            'Examples',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          SwitchListTile(
            title: const Text('Announce digits'),
            subtitle: const Text(
              'Screen readers can identify each key. People nearby may hear the digits you select.',
            ),
            value: _announceDigits,
            onChanged: (value) => setState(() => _announceDigits = value),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: const Icon(Icons.lock_outline),
              title: const Text('PIN login'),
              subtitle: const Text('Try the secure randomized keypad.'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _openPinLogin(context),
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: ListTile(
              leading: const Icon(Icons.payments_outlined),
              title: const Text('Transaction approval'),
              subtitle: const Text('Review a demo bank transfer.'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _openTransactionApproval(context),
            ),
          ),
          const SizedBox(height: 24),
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
