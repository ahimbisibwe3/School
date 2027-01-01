// ignore_for_file: invalid_use_of_protected_member
part of 'principal_staff_screen.dart';

extension _PrincipalStaffScreenStateViewerIsPrincipal on _PrincipalStaffScreenState {
  bool get _viewerIsPrincipal =>
      context.read<AuthProvider>().resolvedRole == UserRole.principal;

  /// Mirrors the staff update rule.
  bool _canManage(StaffAccount staff) {
    if (staff.role == UserRole.principal || staff.role == UserRole.director) {
      return false;
    }
    // Only the Principal manages the Deputy.
    if (staff.role == UserRole.deputyPrincipal) return _viewerIsPrincipal;
    return true;
  }

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _editStaff(StaffAccount staff) async {
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => EditStaffDialog(
        repository: _repository,
        staff: staff,
      ),
    );
    if (saved == true) _snack('Details updated.');
  }

  Future<void> _resendInvite(StaffAccount staff) async {
    setState(() => _busyId = staff.id);
    try {
      await _repository.resendInvite(staff.email);
      _snack('Invite sent to ${staff.email}.');
    } on AppFailure catch (e) {
      _snack(e.message);
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }
}
