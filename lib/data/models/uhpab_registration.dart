import 'uhpab_attempt.dart';

part 'uhpab_registration_paper_ref.dart';

/// The papers registered for one sitting, which is the student's class when
/// UHPAB verified them. The Registrar ticks them from a pre-filled list; a
/// registered paper with no result is missed. One is kept per semester, named
/// by the semester's start date in the calendar (YYYY-MM-DD), because results
/// come back after the next semester has begun.
class UhpabRegistration {
  final String semesterKey;
  final int sittingYear;
  final int sittingSemester;
  final List<RegisteredPaper> papers;

  const UhpabRegistration({
    required this.semesterKey,
    required this.sittingYear,
    required this.sittingSemester,
    required this.papers,
  });

  /// Null if nothing is stored.
  static UhpabRegistration? fromRecord(Map<String, dynamic>? data) {
    if (data == null) return null;
    final papers = data['papers'] as Map? ?? const {};
    return UhpabRegistration(
      semesterKey: data['semesterKey'] as String,
      sittingYear: (data['sittingYear'] as num).toInt(),
      sittingSemester: (data['sittingSemester'] as num).toInt(),
      papers: [
        for (final e in papers.entries)
          RegisteredPaper.fromMap(e.key as String, e.value as Map),
      ]..sort(_inClassOrder),
    );
  }

  /// This registration is for the sitting in that class.
  bool isFor(int year, int semester) =>
      sittingYear == year && sittingSemester == semester;

  bool has(String subjectId) => papers.any((p) => p.subjectId == subjectId);

  Map<String, Object> toMap() => {
        'semesterKey': semesterKey,
        'sittingYear': sittingYear,
        'sittingSemester': sittingSemester,
        'papers': {for (final p in papers) p.subjectId: p.toMap()},
      };

  static int _inClassOrder(RegisteredPaper a, RegisteredPaper b) {
    if (a.retake != b.retake) return a.retake ? 1 : -1;
    if (a.year != b.year) return a.year - b.year;
    if (a.semester != b.semester) return a.semester - b.semester;
    return a.subjectName.compareTo(b.subjectName);
  }

  /// The pre-filled list: the papers of the student's class that are not yet
  /// passed or out of attempts, then the retakes carried from earlier. The
  /// Registrar ticks the ones UHPAB registered.
  static List<RegisteredPaper> candidates({
    required List<PaperRef> current,
    required AttemptsLedger ledger,
  }) {
    final own = {for (final p in current) p.id};
    return [
      for (final p in current)
        if (!ledger.passed(p.id) && !ledger.exhausted(p.id))
          RegisteredPaper(
            subjectId: p.id,
            subjectName: p.name,
            year: p.year,
            semester: p.semester,
            retake: ledger.forPaper(p.id).isNotEmpty,
          ),
      for (final a in ledger.carried())
        if (!own.contains(a.subjectId))
          RegisteredPaper(
            subjectId: a.subjectId,
            subjectName: a.subjectName,
            year: a.year,
            semester: a.semester,
            retake: true,
          ),
    ]..sort(_inClassOrder);
  }
}
