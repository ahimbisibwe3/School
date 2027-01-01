// ignore_for_file: invalid_use_of_protected_member
part of 'admin_students_screen.dart';

extension _StudentAdmissionFieldsCreateIntake on _AdminStudentsScreenState {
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
