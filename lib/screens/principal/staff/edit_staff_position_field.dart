// ignore_for_file: invalid_use_of_protected_member

part of 'edit_staff_dialog.dart';

extension _EditStaffPositionField on _EditStaffDialogState {
  Widget _positionField() {
    if (!_hasEditablePosition) {
      return TextFormField(
        initialValue: widget.staff.positionLabel,
        enabled: false,
        decoration: const InputDecoration(labelText: 'Position'),
      );
    } else if (_loadingPositions) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(8),
          child: SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    } else {
      return DropdownButtonFormField<String>(
        initialValue: _titles.contains(_selectedTitle) ? _selectedTitle : null,
        isExpanded: true,
        decoration: const InputDecoration(labelText: 'Position'),
        items: [
          for (final t in _titles)
            DropdownMenuItem<String>(value: t, child: Text(t)),
        ],
        validator: (v) =>
            (v == null || v.trim().length < 2) ? 'Choose a position' : null,
        onChanged: _submitting
            ? null
            : (t) => setState(() => _selectedTitle = t),
      );
    }
  }
}
