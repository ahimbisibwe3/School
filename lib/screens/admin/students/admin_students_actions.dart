// ignore_for_file: invalid_use_of_protected_member, invalid_use_of_visible_for_testing_member

part of 'admin_students_screen.dart';

extension _AdminStudentsActions on _AdminStudentsScreenState {
  Future<void> _createStudent() async {
    final admissionNumber = _admissionNumberController.text.trim();
    final name = _nameController.text.trim();

    if (admissionNumber.isEmpty ||
        name.isEmpty ||
        _selectedIntake == null ||
        _selectedTrack == null ||
        _selectedYear == null ||
        _selectedSemester == null) {
      setState(() {
        _error = const UnknownFailure(
          'Choose the intake, enter the admission number and name, and select '
          'track, year, and semester.',
        );
      });
      return;
    }

    setState(() {
      _isSubmitting = true;
      _error = null;
    });

    try {
      final set = _parseSet();
      if (!await confirmNumberPrefix(context, _repository,
              intake: _selectedIntake!.id,
              track: _selectedTrack!,
              number: admissionNumber) ||
          !mounted) {
        setState(() => _isSubmitting = false);
        return;
      }
      final mismatch = AdmissionNumber.basicError(admissionNumber);
      if (mismatch != null) throw UnknownFailure(mismatch);
      await _repository.createStudentRecord(
        admissionNumber: admissionNumber,
        name: name,
        programType: _selectedTrack!,
        year: _selectedYear!,
        semester: _selectedSemester!,
        intake: _selectedIntake!.id,
        setNumber: set,
      );
      _nameController.clear();
      // The next admission to the same intake and track gets the next number.
      await _suggestNumber();
      if (mounted) {
        _scaffoldKey.currentState?.closeEndDrawer();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Registered $name.')),
        );
      }
    } on SentForApproval catch (e) {
      // Queued, not an error: clear the form so it cannot be sent twice.
      _nameController.clear();
      if (mounted) {
        _scaffoldKey.currentState?.closeEndDrawer();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message)),
        );
      }
    } on AppFailure catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }
}
