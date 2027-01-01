part of 'bursar_add_fee_screen.dart';

extension _BursarAddFeeProfileMore on _BursarAddFeeScreenState {
  List<Widget> _profileCard(BuildContext context) {
    final student = _student;
    final bio = _bio;
    final contact = _contact;
    if (student == null && bio == null && _profileNote == null) return const [];
    String show(String? v) => (v == null || v.isEmpty) ? 'Not recorded' : v;
    final track = student?.programType ?? _track;
    final rows = <(String, String)>[
      if (track != null)
        ('Series', ProgramSeries.of(track).label),
      if (student?.setNumber != null)
        ('Set', SetKey.numberText(student!.setNumber!)),
      if (student != null) ...[
        ('Intake', show(student.intake)),
        ('Status', student.status.label),
      ],
      if (bio != null) ...[
        ('Date of birth', show(bio['dateOfBirth'])),
        ('District', show(bio['district'])),
        ('Village', show(bio['village'])),
        ('Primary school', show(bio['primarySchool'])),
        ('Secondary school', show(bio['secondarySchool'])),
      ],
      if (contact != null) ...[
        ('Student phone', show(contact.phone)),
        ('Parent name', show(contact.guardianName)),
        ('Parent phone', show(contact.guardianPhone)),
      ],
    ];
    return [
      const SizedBox(height: 12),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Student details',
                  style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: 8),
              for (final r in rows) Text('${r.$1}: ${r.$2}'),
              if (_profileNote != null) Text(_profileNote!),
            ],
          ),
        ),
      ),
    ];
  }
}
