part of 'uhpab_sittings_screen.dart';

extension _UhpabSittingsScreenStateBody on _UhpabSittingsScreenState {
  Widget _body(AttemptsLedger ledger, List<Subject> subjects) {
    final headings = Theme.of(context).textTheme.titleMedium;
    final key = _semesterKey;
    UhpabRegistration? registration;
    for (final r in _registrations) {
      if (r.semesterKey == key && r.isFor(_year, _semester)) registration = r;
    }
    final candidates = UhpabRegistration.candidates(
      current: [
        for (final s in subjects)
          if (s.year == _year && s.semester == _semester)
            PaperRef(
              id: s.id,
              name: s.name,
              year: s.year,
              semester: s.semester,
            ),
      ],
      ledger: ledger,
    );
    final names = <String, String>{
      for (final a in ledger.attempts) a.subjectId: a.subjectName,
    };
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          '${widget.student.name} · $_number',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const Text(
          'Only UHPAB final exams count. A missed paper uses no attempt '
          'and is carried as a retake.',
        ),
        if (key == null)
          const Text(
            "This semester's dates are not set. Set them in the semester "
            'calendar first.',
          ),
        if (_busy) const LinearProgressIndicator(),
        const SizedBox(height: 16),
        RegistrationCard(
          classLabel: 'Year $_year, Semester $_semester',
          candidates: candidates,
          saved: registration,
          canEdit: _canEdit && key != null,
          busy: _busy,
          onSave: _saveRegistration,
        ),
        if (registration != null && registration.papers.isNotEmpty) ...[
          const SizedBox(height: 24),
          Text('Record the sitting', style: headings),
          for (final p in registration.papers)
            Card(
              child: ListTile(
                title: Text(p.subjectName),
                subtitle: Text(
                  ledger.recordedFor(p.subjectId, _year, _semester)
                      ? 'Recorded for this sitting'
                      : 'Registered · no result yet',
                ),
                trailing: _canType &&
                        !ledger.recordedFor(p.subjectId, _year, _semester)
                    ? TextButton(
                        onPressed: _busy ? null : () => _record(p, ledger),
                        child: const Text('Record'),
                      )
                    : null,
              ),
            ),
        ],
        const SizedBox(height: 24),
        Text('History by paper', style: headings),
        if (ledger.attempts.isEmpty) const Text('No sittings recorded.'),
        for (final id in names.keys)
          PaperHistoryCard(
            paperName: names[id]!,
            subjectId: id,
            sittings: ledger.forPaper(id),
            ledger: ledger,
            onCorrect: _canType && !_busy ? (a) => _correct(a, ledger) : null,
          ),
      ],
    );
  }
}
