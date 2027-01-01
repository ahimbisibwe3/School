import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../data/services/student_account_api.dart';
import '../../../widgets/common/confirm_identity.dart';
import 'settings_section_label.dart';

/// "Delete my account" for a student. The account keeps working for 30 days
/// and can be restored from here; then the login and what the student added
/// (photo, username, extra email) are erased. The school keeps the student's
/// records, and a student who has left asks the Registrar to erase those.
class StudentDeleteAccountCard extends StatefulWidget {
  const StudentDeleteAccountCard({super.key});

  @override
  State<StudentDeleteAccountCard> createState() => _State();
}

class _State extends State<StudentDeleteAccountCard> {
  final _api = StudentAccountApi();
  DateTime? _dueAt;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _api.status().then((s) {
      if (mounted) setState(() => _dueAt = s.deletionDueAt);
    }).catchError((_) {});
  }

  @override
  void dispose() {
    _api.close();
    super.dispose();
  }

  String _date(DateTime d) => DateFormat('d MMM y').format(d);

  Future<void> _run(Future<void> Function() action) async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      await action();
    } catch (e) {
      messenger.showSnackBar(SnackBar(
        content: Text(e is AppFailure ? e.message : 'Something went wrong. Try again.'),
      ));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete() async {
    final sure = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete your account?'),
        content: const SingleChildScrollView(
          child: Text(
            'Your account keeps working for 30 days. You can change your '
            'mind here at any time before then.\n\n'
            'After 30 days your sign-in, username, extra email and photo are '
            'erased for good, and you will need a new activation code from '
            'the Registrar to use the app again.\n\n'
            'The school keeps your records: results, fees, attendance and '
            'the contacts it holds. Ask the Registrar if you want those '
            'erased after you leave.\n\n'
            'A parent or guardian viewing your records will lose access.',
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
      final due = await _api.requestDeletion();
      if (mounted) setState(() => _dueAt = due);
    });
  }

  Future<void> _keep() => _run(() async {
        await _api.cancelDeletion();
        if (mounted) setState(() => _dueAt = null);
      });

  @override
  Widget build(BuildContext context) {
    final due = _dueAt;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SettingsSectionLabel(text: 'Delete account'),
        const SizedBox(height: 8),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  due == null
                      ? 'Your sign-in and what you added are erased 30 days '
                          'after you ask. The school keeps your records.'
                      : 'Your account will be erased on ${_date(due)}. '
                          'Until then you can keep it.',
                  style: AppTypography.caption(context),
                ),
                const SizedBox(height: 12),
                if (due == null)
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.error,
                      side: const BorderSide(color: AppColors.error),
                    ),
                    icon: const Icon(Icons.delete_forever, size: 18),
                    label: const Text('Delete my account'),
                    onPressed: _busy ? null : _delete,
                  )
                else
                  FilledButton(
                    onPressed: _busy ? null : _keep,
                    child: const Text('Keep my account'),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
