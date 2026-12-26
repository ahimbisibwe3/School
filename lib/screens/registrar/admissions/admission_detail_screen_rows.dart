part of 'admission_detail_screen.dart';

extension _AdmissionRows on _AdmissionDetailScreenState {
  List<Widget> _applicationRows(AdmissionRecord r) {
    return [
      _row('Reference', r.reference),
      _row('Intake', intakeTitle(r.intake)),
      for (var i = 0; i < r.programmes.length; i++)
        _row('Choice ${i + 1}', programmeLabel(r.programmes[i])),
      _row(
        'Application fee',
        switch (r.paymentStatus) {
          'confirmed' => 'Confirmed by the Bursar',
          'awaiting' => 'Waiting for the Bursar',
          'rejected' => 'Not accepted',
          _ => 'Not yet paid',
        },
      ),
      _row('Stage', stageLabel(_stage)),
      _row('Reason', _stage == 'rejected' ? _reason : ''),
      _admittedRow(r),
    ];
  }

  /// The number the applicant was admitted under; opens that student unless
  /// this screen was itself opened from the student.
  Widget _admittedRow(AdmissionRecord r) {
    if (r.admittedNumber.isEmpty) return const SizedBox.shrink();
    if (widget.openedFromStudent) return _row('Admitted as', r.admittedNumber);
    return InkWell(
      onTap: () => openStudentOf(context, r.admittedNumber),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          children: [
            const SizedBox(width: 130, child: Text('Admitted as')),
            Expanded(
              child: Text(
                r.admittedNumber,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.primary,
                  decoration: TextDecoration.underline,
                ),
              ),
            ),
            const Icon(Icons.chevron_right),
          ],
        ),
      ),
    );
  }

  List<Widget> _applicantRows(AdmissionRecord r) {
    return [
      _heading('Applicant'),
      _row('Gender', r.text('gender') == 'female' ? 'Female' : 'Male'),
      _row('Date of birth', r.text('dateOfBirth')),
      _row('Phone', r.text('phone')),
      _row('Email', r.text('email')),
      _row('NIN or birth cert.', r.text('nationalId')),
      _row('Parent or guardian', r.text('sponsorName')),
      _row('Parent or guardian phone', r.text('sponsorPhone')),
      _heading('Education'),
      _row('Previous school', r.text('previousSchool')),
      _row('UNEB index', r.text('indexNumber')),
      for (final g in r.grades) _row(g.subject, g.grade),
    ];
  }
}
