// ignore_for_file: invalid_use_of_protected_member, invalid_use_of_visible_for_testing_member

part of 'principal_staff_screen.dart';

extension _PrincipalStaffActions on _PrincipalStaffScreenState {
  Future<void> _addStaff() async {
    final created = await showDialog<(String, String)>(
      context: context,
      barrierDismissible: false,
      builder: (_) => AddStaffDialog(repository: _repository),
    );
    if (created == null) return;
    _snack('Account created. An email was sent so they can set a password.');
    // Once registration is closed their phone is not recognised, so they need
    // a first code to get in: hand it over now.
    if (await RegistrationRepository().fetchOpen() || !mounted) return;
    await issueAccessCodeFor(
      context,
      uid: created.$1,
      name: created.$2,
      askFirst: false,
    );
  }

  Future<void> _toggleStatus(StaffAccount staff) async {
    final suspending = staff.isActive;

    final String title;
    final String body;
    final String action;
    if (suspending) {
      title = 'Suspend ${staff.name}?';
      body = 'They will be signed out and unable to sign in until you '
          'reactivate them.';
      action = 'Suspend';
    } else {
      title = 'Reactivate ${staff.name}?';
      body = 'They will be able to sign in again.';
      action = 'Reactivate';
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(action),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    if (!mounted || !await confirmIdentity(context)) return;

    setState(() => _busyId = staff.id);
    try {
      await _repository.setStatus(
        staffId: staff.id,
        status: suspending ? StaffStatus.suspended : StaffStatus.active,
      );
      if (suspending) unawaited(AccessCleanup.cancel(staff.id));
      _snack(
        suspending
            ? '${staff.name} suspended.'
            : '${staff.name} reactivated.',
      );
    } on AppFailure catch (e) {
      _snack(e.message);
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }
}
