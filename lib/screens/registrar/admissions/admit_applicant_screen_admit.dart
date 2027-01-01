// ignore_for_file: invalid_use_of_protected_member
part of 'admit_applicant_screen.dart';

extension _AdmitApplicantScreenStateAdmit on _AdmitApplicantScreenState {
  Future<void> _admit() async {
    final intake = _intake;
    final track = _track;
    final number = AdmissionNumber.normalize(_number.text.trim());
    final setText = _set.text.trim();
    final set = num.tryParse(setText);
    final letter = _letter.read();
    if (_created == null) {
      String? problem;
      if (intake == null || !intake.isAdmitting) {
        problem = 'This intake is not open for admission.';
      } else if (track == null || number.isEmpty) {
        problem = 'Choose the programme and enter the admission number.';
      } else if (setText.isNotEmpty &&
          (set == null || set < 1 || set > 999)) {
        problem = 'The set must be a number from 1 to 999.';
      } else if (letter.problem != null) {
        problem = letter.problem;
      }
      if (problem != null) {
        setState(() => _error = UnknownFailure(problem));
        return;
      }
      if (!await confirmNumberPrefix(context, _students,
              intake: intake!.id, track: track!, number: number) ||
          !mounted) {
        return;
      }
      if (!await _sure(number) || !mounted) return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });
    final messenger = ScaffoldMessenger.of(context);
    try {
      if (_created == null) {
        // Before anything is created: a letter the Bursar has not cleared
        // must not leave a student record behind.
        await _api.checkLetterReady(widget.record.id);
        final mismatch = AdmissionNumber.basicError(number);
        if (mismatch != null) throw UnknownFailure(mismatch);
        await _students.createStudentRecord(
          admissionNumber: number,
          name: widget.record.fullName,
          programType: track!,
          year: 1,
          semester: 1,
          intake: intake!.id,
          setNumber: set,
        );
        _created = number;
        await _carryOver(number);
      }
      await _api.markAdmitted(widget.record.id, _created!);
      messenger.showSnackBar(SnackBar(
        content: Text(_missed.isEmpty
            ? 'Admitted as $_created.'
            : 'Admitted as $_created. Add the ${_missed.join(' and ')} on the '
                'student\'s record; it was not saved.'),
      ));
      if (mounted) Navigator.of(context).pop(true);
    } on SentForApproval catch (e) {
      // Queued for the Registrar; the application is left as it is.
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
      if (mounted) Navigator.of(context).pop(false);
    } on AppFailure catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  // The student exists by now, so a failure here is reported, not thrown.
  Future<void> _carryOver(String number) async {
    final bio = StudentBioRepository();
    final key = AdmissionNumber.bioKey(number);
    try {
      await bio.save(key, {
        for (final field in StudentBioRepository.fields) field: '',
        'dateOfBirth': widget.record.text('dateOfBirth'),
        'secondarySchool': widget.record.text('previousSchool'),
      });
    } on AppFailure {
      _missed.add('bio data');
    }
    // The contacts from the application, so the Bursar finds them too.
    try {
      await StudentContactRepository().save(
        key,
        StudentContact(
          phone: widget.record.text('phone'),
          email: widget.record.text('email'),
          guardianName: widget.record.text('sponsorName'),
          guardianPhone: widget.record.text('sponsorPhone'),
        ),
        office: Office.registrar,
      );
    } on AppFailure {
      _missed.add('contact details');
    }
    final photo = widget.photo;
    if (photo == null) return;
    try {
      await bio.saveOfficialPhoto(key, photo);
    } on AppFailure {
      _missed.add('photo');
    }
  }
}
