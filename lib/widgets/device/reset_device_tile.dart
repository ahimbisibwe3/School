import 'package:material_ui/material_ui.dart';

import '../../core/errors/app_failure.dart';
import '../../data/services/student_account_api.dart';

/// Clears a device's staff or student lock, using the code its blocked screen
/// shows. Director, Principal and Deputy: any device. Registrar: students only
/// (the Worker enforces this).
class ResetDeviceTile extends StatelessWidget {
  const ResetDeviceTile({super.key});

  Future<void> _reset(BuildContext context) async {
    final controller = TextEditingController();
    final code = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset a device'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Device code'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(controller.text),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
    if (code == null || code.trim().isEmpty || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final api = StudentAccountApi();
    var message = 'Device reset.';
    try {
      await api.resetDevice(code.trim());
    } on AppFailure catch (e) {
      message = e.message;
    } finally {
      api.close();
    }
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) => ListTile(
        leading: const Icon(Icons.phonelink_erase),
        title: const Text('Reset a device'),
        subtitle: const Text('Allow a device to change between staff and student'),
        onTap: () => _reset(context),
      );
}
