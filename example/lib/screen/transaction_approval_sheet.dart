import 'package:material_ui/material_ui.dart';
import 'package:secure_scramble_keypad_example/widgets/demo_pin_entry.dart';

class TransactionApprovalSheet extends StatelessWidget {
  final bool announceDigits;

  const TransactionApprovalSheet({super.key, required this.announceDigits});

  Widget _buildTransactionDetails(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      children: [
        Text(
          'Review transaction',
          style: theme.textTheme.titleLarge,
        ),
        const SizedBox(height: 24),
        Text(
          'RM 250.00',
          style: theme.textTheme.headlineMedium,
        ),
        const SizedBox(height: 12),
        Text(
          'To: Ahmad Ibrahim',
          style: theme.textTheme.bodyLarge,
        ),
        const SizedBox(height: 8),
        Text(
          'Demo transaction',
          style: theme.textTheme.bodySmall,
        ),
      ],
    );
  }

  Widget _buildCancelButton(BuildContext context) {
    return TextButton(
      onPressed: () => Navigator.of(context).pop(false),
      child: const Text('Cancel'),
    );
  }

  Widget _buildPinEntry(BuildContext context) {
    return DemoPinEntry(
      announceDigits: announceDigits,
      title: 'Enter PIN to approve',
      onVerified: () => Navigator.of(context).pop(true),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildTransactionDetails(context),
            const SizedBox(height: 24),
            _buildPinEntry(context),
            const SizedBox(height: 16),
            _buildCancelButton(context),
          ],
        ),
      ),
    );
  }
}
