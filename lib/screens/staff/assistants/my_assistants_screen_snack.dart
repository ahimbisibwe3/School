// ignore_for_file: invalid_use_of_protected_member
part of 'my_assistants_screen.dart';

extension _MyAssistantsScreenStateSnack on _MyAssistantsScreenState {
  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _toggle(StaffAccount s) async {
    final suspending = s.isActive;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          suspending ? 'Suspend ${s.name}?' : 'Reactivate ${s.name}?',
        ),
        content: Text(
          suspending
              ? 'They will be signed out and unable to sign in until you '
                    'reactivate them.'
              : 'They will be able to sign in again.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(suspending ? 'Suspend' : 'Reactivate'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    setState(() => _busyId = s.id);
    try {
      await _repository.setStatus(
        staffId: s.id,
        status: suspending ? StaffStatus.suspended : StaffStatus.active,
      );
      if (suspending) unawaited(AccessCleanup.cancel(s.id));
      _snack(suspending ? '${s.name} suspended.' : '${s.name} reactivated.');
    } on AppFailure catch (e) {
      _snack(e.message);
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }
}
