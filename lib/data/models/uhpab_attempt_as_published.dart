part of 'uhpab_attempt.dart';

extension UhpabAttemptAsPublished on UhpabAttempt {
  /// This entry, published.
  UhpabAttempt asPublished() => UhpabAttempt._(
        subjectId: subjectId,
        subjectName: subjectName,
        year: year,
        semester: semester,
        sitting: sitting,
        sittingYear: sittingYear,
        sittingSemester: sittingSemester,
        outcome: outcome,
        mark: mark,
        attempt: attempt,
        legacy: legacy,
        published: true,
        corrected: corrected,
      );

  /// The entry's ID: `<subjectId>_<sitting>`. Matches the rules.
  String get id => '${subjectId}_$sitting';

  /// What is stored, without the admission number and the stamps.
  Map<String, Object> toMap() => {
        'subjectId': subjectId,
        'subjectName': subjectName,
        'year': year,
        'semester': semester,
        'sitting': sitting,
        'sittingYear': sittingYear,
        'sittingSemester': sittingSemester,
        'outcome': outcome.name,
        if (mark != null) 'mark': mark!,
        if (attempt != null) 'attempt': attempt!,
        if (published) 'published': true,
        if (corrected) 'corrected': true,
      };

  String get markLabel {
    final m = mark;
    if (m == null) return '';
    return m == m.roundToDouble() ? m.toStringAsFixed(0) : m.toStringAsFixed(1);
  }

  /// For example `45 · Fail` or `Missed`.
  String get summary =>
      mark == null ? outcome.label : '$markLabel · ${outcome.label}';
}
