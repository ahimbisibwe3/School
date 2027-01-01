part of 'student_draft.dart';

List<String> _draftProblems(StudentDraft d) => [
        if (d.title.trim().isEmpty) 'Give the circular a title.',
        if (d.block.label.trim().isEmpty) 'Give the class a heading.',
        if (d.has('fees') && d.block.lines.isEmpty) 'Add the fee lines, or take out Fees.',
        if (d.has('fees') && d.block.lines.any((l) => l.name.trim().isEmpty || l.amount < 0))
          'Every fee line needs a name and an amount.',
        if (d.has('requirements') && d.block.requirements.any((r) => r.name.trim().isEmpty))
          'Every requirement needs a name.',
        if (d.has('reporting') && d.dates != null) ...d.dates!.problems,
        if (d.has('before') && d.balance != null) ...d.balance!.problems,
        if (d.shownBio.length > 12) 'Show at most 12 details about the student.',
      ];

Map<String, dynamic> _draftToSnapshot(StudentDraft d) => {
        'title': d.title,
        'intro': d.intro,
        'closing': d.closing,
        'payment': d.payment.toMap(),
        'class': d.block.toMap(),
        'dates': d.dates?.toMap(),
        'balance': d.balance?.toMap(),
        'bio': [
          for (final r in d.shownBio)
            {'label': r.label.trim(), 'value': r.value.trim()},
        ],
        'hidden': [
          for (final s in StudentDraft.sections.keys)
            if (d.removed.contains(s)) s,
        ],
      };

StudentDraft _draftCopy(
  StudentDraft d,
  String? title,
  String? intro,
  String? closing,
  CircularPayment? payment,
  CircularClass? block,
  CircularDates? dates,
  bool clearDates,
  CarriedBalance? balance,
  bool clearBalance,
  List<DraftBioRow>? bio,
  Set<String>? removed,
) =>
      StudentDraft(
        title: title ?? d.title,
        intro: intro ?? d.intro,
        closing: closing ?? d.closing,
        payment: payment ?? d.payment,
        block: block ?? d.block,
        dates: clearDates ? null : dates ?? d.dates,
        balance: clearBalance ? null : balance ?? d.balance,
        bio: bio ?? d.bio,
        removed: removed ?? d.removed,
      );
