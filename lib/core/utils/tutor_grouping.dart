import '../../data/models/subject.dart';
import '../../data/models/tutor_account.dart';
import '../../data/models/tutor_assignment.dart';
import 'class_catalogue.dart';

/// One tutor under one heading, with the subjects taught there.
typedef TutorRow = ({TutorAccount tutor, String subjects});

/// A course heading and its tutors.
typedef TutorGroup = ({String heading, List<TutorRow> rows});

const waitingHeading = 'Waiting for approval';
const noSubjectsHeading = 'No subjects yet';

/// Tutors under each course they teach (a tutor of two courses is under
/// both), A to Z. Those waiting for approval come first and those with no
/// subject last. [query] matches a name, a course or a subject.
List<TutorGroup> groupTutors(
  List<TutorAccount> tutors,
  List<TutorAssignment> assignments,
  List<Subject> subjects, {
  String query = '',
}) {
  final byId = {for (final s in subjects) s.id: s};
  final q = query.trim().toLowerCase();
  final rows = <String, List<TutorRow>>{};
  final order = <String, int>{};

  void add(String heading, int rank, TutorAccount tutor, String taught) {
    if (!'${tutor.name} $heading $taught'.toLowerCase().contains(q)) return;
    order[heading] = rank;
    rows.putIfAbsent(heading, () => []).add((tutor: tutor, subjects: taught));
  }

  for (final tutor in tutors) {
    final taught = <String, Set<String>>{};
    final ranks = <String, int>{};
    for (final a in assignments) {
      final subject = byId[a.subjectId];
      if (a.tutorId != tutor.id || subject == null) continue;
      final series = seriesOf(subject.programType);
      final heading = '${series.label} · ${courseOf(subject.programType)}';
      taught.putIfAbsent(heading, () => {}).add(subject.name);
      ranks[heading] = series.index;
    }
    if (tutor.status == AccountStatus.pending) {
      add(waitingHeading, -1, tutor, '');
    } else if (taught.isEmpty) {
      add(noSubjectsHeading, CourseSeries.values.length, tutor, '');
    } else {
      for (final group in taught.entries) {
        add(group.key, ranks[group.key]!, tutor,
            (group.value.toList()..sort()).join(', '));
      }
    }
  }

  final headings = rows.keys.toList()
    ..sort((a, b) {
      final r = order[a]!.compareTo(order[b]!);
      return r != 0 ? r : a.compareTo(b);
    });
  return [
    for (final heading in headings)
      (
        heading: heading,
        rows: rows[heading]!
          ..sort((a, b) =>
              a.tutor.name.toLowerCase().compareTo(b.tutor.name.toLowerCase())),
      ),
  ];
}
