// ignore_for_file: invalid_use_of_protected_member
part of 'director_staff_screen.dart';

extension _DirectorStaffScreenStateSnack on _DirectorStaffScreenState {
  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _run(String id, Future<String> Function() action) async {
    setState(() => _busyId = id);
    try {
      _snack(await action());
    } on AppFailure catch (e) {
      _snack(e.message);
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  Future<void> _toggleStaff(StaffAccount s) async {
    final suspending = s.isActive;
    if (!await confirmAction(
      context,
      suspending ? 'Suspend ${s.name}?' : 'Reactivate ${s.name}?',
    )) {
      return;
    }
    await _run(s.id, () async {
      await _staffRepository.setStatus(
        staffId: s.id,
        status: suspending ? StaffStatus.suspended : StaffStatus.active,
      );
      if (suspending) unawaited(AccessCleanup.cancel(s.id));
      return suspending ? '${s.name} suspended.' : '${s.name} reactivated.';
    });
  }

  Future<void> _terminateStaff(StaffAccount s) async {
    final ending = await showDialog<Termination>(
      context: context,
      builder: (_) => TerminateDialog(
        name: s.name,
        consequence:
            'They lose all access straight away and move to the '
            'Archive.',
      ),
    );
    if (ending == null || !mounted) return;
    await _run(s.id, () async {
      await _exits.terminateStaff(s.id, ending.reason, ending.note);
      unawaited(AccessCleanup.cancel(s.id));
      return '${s.name} terminated.';
    });
  }

  Future<void> _reinstateStaff(StaffAccount s) async {
    if (!await confirmAction(context, 'Reinstate ${s.name}?')) return;
    await _run(s.id, () async {
      await _exits.reinstateStaff(s.id);
      return '${s.name} reinstated.';
    });
  }

  Future<void> _toggleTutor(TutorAccount t) async {
    final suspending = t.isActive;
    if (!await confirmAction(
      context,
      suspending ? 'Suspend ${t.name}?' : 'Reactivate ${t.name}?',
    )) {
      return;
    }
    await _run(t.id, () async {
      await _tutorRepository.updateTutorStatus(
        tutorId: t.id,
        status: suspending ? AccountStatus.suspended : AccountStatus.active,
      );
      if (suspending) unawaited(AccessCleanup.cancel(t.id));
      return suspending ? '${t.name} suspended.' : '${t.name} reactivated.';
    });
  }
}
