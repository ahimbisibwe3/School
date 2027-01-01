// ignore_for_file: invalid_use_of_protected_member

part of 'admin_students_screen.dart';

/// The intake, number prefix and set fields on the admission form. The number
/// is suggested from the intake and track (one more than the highest under the
/// prefix); the Registrar can change the prefix, the number and the set.
extension _StudentAdmissionFields on _AdminStudentsScreenState {
  Intake? get _selectedIntake =>
      _openIntakes.where((i) => i.id == _selectedIntakeId).firstOrNull;

  /// The intake picker: open intakes only, a plus to open a new one, and a
  /// link to the Intakes screen to close, reopen and set up intakes.
  Widget _buildIntakeFields() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: _buildIntakeDropdown()),
            IconButton(
              icon: const Icon(Icons.add_circle_outline),
              tooltip: 'New intake',
              onPressed: _createIntake,
            ),
          ],
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: _manageIntakes,
            icon: const Icon(Icons.tune),
            label: const Text('Manage intakes'),
          ),
        ),
      ],
    );
  }

  Widget _buildIntakeDropdown() {
    return StreamBuilder<List<Intake>>(
      stream: _intakes,
      builder: (context, snap) {
        if (snap.hasError) {
          return const Text('Could not load the intakes.');
        }
        final all = snap.data;
        if (all == null) return const LinearProgressIndicator();
        // Closed and UHPAB-verified intakes are never offered.
        _openIntakes = [
          for (final intake in all)
            if (intake.isAdmitting) intake,
        ];
        if (_pendingIntakeRefresh && _selectedIntake != null) {
          _pendingIntakeRefresh = false;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _refreshAdmissionDefaults();
          });
        }
        return DropdownButtonFormField<String>(
          initialValue: _selectedIntake?.id,
          decoration: const InputDecoration(labelText: 'Intake'),
          hint: Text(
            _openIntakes.isEmpty ? 'No intake is open' : 'Choose an intake',
          ),
          items: [
            for (final intake in _openIntakes)
              DropdownMenuItem(value: intake.id, child: Text(intake.label)),
          ],
          onChanged: _openIntakes.isEmpty
              ? null
              : (id) {
                  setState(() => _selectedIntakeId = id);
                  _refreshAdmissionDefaults();
                },
        );
      },
    );
  }
}
