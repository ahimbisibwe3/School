import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/services/device_access_api.dart';
import '../common/confirm_identity.dart';
import 'device_access_flow.dart';

/// Settings entry for a plain staff member or tutor: delete my account.
/// The account keeps working for 30 days and can be kept from here; then the
/// login and personal details are erased. The school keeps its records (marks,
/// files, reports), which then show "Former staff member". Directors,
/// Principal, Deputy, Registrar and Bursar do not get this: the Worker refuses
/// them (403).
class DeleteAccountTile extends StatefulWidget {
  const DeleteAccountTile({super.key});

  @override
  State<DeleteAccountTile> createState() => _DeleteAccountTileState();
}

class _DeleteAccountTileState extends State<DeleteAccountTile> {
  final _api = DeviceAccessApi();
  DateTime? _dueAt;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _api.accountDeletionDueAt().then((due) {
      if (mounted) setState(() => _dueAt = due);
    }).catchError((_) {});
  }

  @override
  void dispose() {
    _api.close();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      await action();
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(DeviceAccessFlow.messageFor(e))));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _keep() => _run(() async {
        await _api.cancelAccountDeletion();
        if (mounted) setState(() => _dueAt = null);
      });

  Future<void> _delete() async {
    final sure = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete your account?'),
        content: const SingleChildScrollView(
          child: Text(
            'Your account keeps working for 30 days. You can change your '
            'mind here at any time before then.\n\n'
            'After 30 days you lose access, and your sign-in, photo, name, '
            'email and phone are erased for good.\n\n'
            'The school keeps its records: the files you uploaded, marks, '
            'reports and notices stay, shown as "Former staff member". '
            'Your files pass to the school.',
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
    if (sure != true || !mounted) return;
    if (!await confirmIdentity(context,
        action: 'delete your account', allowBiometric: true)) return;
    await _run(() async {
      final due = await _api.requestAccountDeletion();
      if (mounted) setState(() => _dueAt = due);
    });
  }

  @override
  Widget build(BuildContext context) {
    final due = _dueAt;
    if (due != null) {
      return ListTile(
        leading: const Icon(Icons.restore),
        title: const Text('Keep my account'),
        subtitle: Text(
          'It will be erased on ${DateFormat('d MMM y').format(due)}.',
        ),
        onTap: _busy ? null : _keep,
      );
    }
    return ListTile(
      leading: const Icon(Icons.delete_forever, color: Colors.red),
      title: const Text(
        'Delete my account',
        style: TextStyle(color: Colors.red),
      ),
      subtitle: const Text('You have 30 days to change your mind.'),
      onTap: _busy ? null : _delete,
    );
  }
}
