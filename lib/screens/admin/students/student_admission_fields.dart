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

  /// Opens a new intake and selects it (it starts open for admission).
  Future<void> _createIntake() async {
    final label = await askIntakeLabel(context);
    if (label == null || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await IntakeRepository().create(label);
      if (!mounted) return;
      setState(() {
        _selectedIntakeId = label;
        _pendingIntakeRefresh = true;
      });
      messenger.showSnackBar(SnackBar(content: Text('Opened $label.')));
    } on AppFailure catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  /// Closes the panel and opens the Intakes screen.
  void _manageIntakes() {
    Navigator.of(context).pop();
    context.push(AppRoutes.registrarIntakes);
  }

  /// The number prefix, a button to suggest again, and the set.
  List<Widget> _buildNumberFields() => [
        AppTextField(
          controller: _prefixController,
          label: 'Number prefix (before the running number)',
          onChanged: (_) => _suggestNumber(),
        ),
        const SizedBox(height: 12),
        AppTextField(
          controller: _admissionNumberController,
          label: 'Admission number',
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: _suggestNumber,
            icon: const Icon(Icons.refresh),
            label: const Text('Suggest the next number'),
          ),
        ),
        AppTextField(
          controller: _setController,
          label: 'Set (optional)',
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
        ),
      ];

  /// A new intake or track: fills the prefix, the set from the intake, and a
  /// suggested number.
  Future<void> _refreshAdmissionDefaults() async {
    final intake = _selectedIntake;
    final track = _selectedTrack;
    if (intake == null || track == null) return;
    final set = intake.setFor(track);
    _setController.text = set == null ? '' : Intake.formatSet(set);
    String? usual;
    try {
      usual = AdmissionNumberSuggester.classPrefix(
        await _repository.numbersInClass(intake.id, track),
      );
    } on AppFailure {
      // The intake and track prefix is enough.
    }
    _prefixController.text = usual ??
        AdmissionNumberSuggester.prefixFor(intake: intake.label, track: track);
    await _suggestNumber();
  }
}
