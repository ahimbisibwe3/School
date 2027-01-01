part of 'student_draft.dart';

StudentDraft _draftStart(
  Circular circular,
  CircularClass block,
  CircularDates? dates,
  CarriedBalance? balance,
  Map<String, String> bioValues,
) =>
      StudentDraft(
        title: circular.title,
        intro: circular.intro,
        closing: circular.closing,
        payment: circular.payment,
        block: block,
        dates: dates,
        balance: balance,
        bio: [
          for (final e in Circular.bioFields.entries)
            DraftBioRow(
              label: e.value,
              value: bioValues[e.key] ?? '',
              on: circular.bio[e.key] ?? false,
            ),
        ],
        removed: {...circular.hidden.where(StudentDraft.sections.containsKey)},
      );

StudentDraft _draftFromSnapshot(Map<String, dynamic> s) {
    Map<String, dynamic> map(Object? v) =>
        Map<String, dynamic>.from(v as Map? ?? const {});
    return StudentDraft(
      title: s['title'] as String? ?? '',
      intro: s['intro'] as String? ?? '',
      closing: s['closing'] as String? ?? '',
      payment: CircularPayment.fromMap(map(s['payment'])),
      block: CircularClass.fromMap(map(s['class'])),
      dates: s['dates'] == null ? null : CircularDates.fromMap(map(s['dates'])),
      balance:
          s['balance'] == null ? null : CarriedBalance.fromMap(map(s['balance'])),
      bio: [
        for (final r in s['bio'] as List? ?? const [])
          if (r is Map && r['label'] is String && r['value'] is String)
            DraftBioRow(label: r['label'] as String, value: r['value'] as String),
      ],
      removed: {
        for (final h in s['hidden'] as List? ?? const [])
          if (h is String && StudentDraft.sections.containsKey(h)) h,
      },
    );
}

List<DraftBioRow> _draftShownBio(StudentDraft d) => [
      for (final r in d.bio)
        if (r.on && r.value.trim().isNotEmpty && r.label.trim().isNotEmpty) r,
    ];
