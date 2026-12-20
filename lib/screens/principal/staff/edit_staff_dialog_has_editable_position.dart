// ignore_for_file: invalid_use_of_protected_member
part of 'edit_staff_dialog.dart';

extension _EditStaffDialogStateHasEditablePosition on _EditStaffDialogState {
  /// Only custom staff have an editable title.
  bool get _hasEditablePosition => widget.staff.role == UserRole.staffMember;

  Future<void> _loadPositions() async {
    var custom = <StaffPosition>[];
    try {
      custom = await widget.positionRepository.fetchCustomPositions();
    } catch (_) {
      // Still usable: the current title stays selectable.
    }
    if (!mounted) return;
    final titles = <String>{
      if (_selectedTitle != null && _selectedTitle!.isNotEmpty) _selectedTitle!,
      for (final p in custom) p.title,
    };
    setState(() {
      _titles = titles.toList();
      _loadingPositions = false;
    });
  }
}
