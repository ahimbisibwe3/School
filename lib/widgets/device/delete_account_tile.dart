import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/services/device_access_api.dart';
import '../common/confirm_identity.dart';
import 'device_access_flow.dart';

/// Settings entry for a plain staff member or tutor: delete my account.
/// The account ends now; after 30 days the login and personal details are
/// erased. The school keeps its records (marks, files, reports), which then
/// show "Former staff member". Directors, Principal, Deputy, Registrar and
/// Bursar do not get this: the Worker refuses them (403).
class DeleteAccountTile extends StatelessWidget {
  const DeleteAccountTile({super.key});

  Future<void> _delete(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final sure = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete your account?'),
        content: const SingleChildScrollView(
          child: Text(
            'You lose access to the app now.\n\n'
            'After 30 days your sign-in, photo, name, email and phone are '
            'erased for good.\n\n'
            'The school keeps its records: the files you uploaded, marks, '
            'reports and notices stay, shown as "Former staff member". '
            'Your files pass to the school.\n\n'
            'Within the 30 days only the Leading Director can bring you back.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete my account'),
          ),
        ],
      ),
    );
    if (sure != true || !context.mounted) return;
    if (!await confirmIdentity(context, action: 'delete your account')) return;

    final api = DeviceAccessApi();
    try {
      final due = await api.requestAccountDeletion();
      messenger.showSnackBar(SnackBar(
        content: Text(
          'Account ended. Your details will be erased on '
          '${DateFormat('d MMM y').format(due)}.',
        ),
      ));
      // The live copy of the record ends the session and the router moves on.
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(DeviceAccessFlow.messageFor(e))));
    } finally {
      api.close();
    }
  }

  @override
  Widget build(BuildContext context) => ListTile(
        leading: const Icon(Icons.delete_forever, color: Colors.red),
        title: const Text(
          'Delete my account',
          style: TextStyle(color: Colors.red),
        ),
        subtitle: const Text('Your details are erased after 30 days.'),
        onTap: () => _delete(context),
      );
}
