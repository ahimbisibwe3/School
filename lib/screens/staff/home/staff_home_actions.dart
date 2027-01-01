// ignore_for_file: invalid_use_of_protected_member, invalid_use_of_visible_for_testing_member

part of 'staff_home_screen.dart';

extension _StaffHomeActions on _StaffHomeScreenState {
  Future<_Unfinished> _load() async {
    final role = context.read<AuthProvider>().resolvedRole;
    final access = StaffAccess(role);
    var drafts = <Timetable>[];
    var pending = 0;

    // Academic roles only; a failed read is skipped.
    if (access.canSeeAcademic) {
      try {
        drafts = await TimetableRepository().fetchDrafts(limit: 5);
      } catch (_) {}
    }
    // Reviewing tutor posts belongs to the Principal and Deputy only.
    if (role != null && role.canModeratePublic) {
      try {
        pending = await PublicPostRepository().countPending();
      } catch (_) {}
    }
    return _Unfinished(drafts, pending);
  }

  Future<void> _refresh() async {
    final next = _load();
    setState(() => _future = next);
    await next;
  }

  Future<void> _open(String route) async {
    await context.push(route);
    if (mounted) _refresh();
  }
}
