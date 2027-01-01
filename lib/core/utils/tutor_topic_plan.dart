import '../../data/models/subject.dart';
import '../../data/models/tutor_assignment.dart';

/// When [tutorId] takes [picked] topics, a tutor who holds the whole subject
/// is given the rest explicitly, so each topic has the tutors meant for it.
/// Returns the new topics for that other tutor's assignment, keyed by
/// assignment id; empty when nothing else changes (including when [picked] is
/// every topic, which would leave the other tutor with none).
Map<String, List<String>> topicsLeftToWholeSubjectHolders({
  required List<String> allTopics,
  required List<TutorAssignment> assignments,
  required String tutorId,
  required List<String> picked,
}) {
  if (picked.isEmpty) return {};
  final rest = [
    for (final t in allTopics)
      if (!picked.contains(t)) t,
  ];
  if (rest.isEmpty) return {};
  return {
    for (final a in assignments)
      if (a.tutorId != tutorId && a.coversWholeSubject) a.id: rest,
  };
}

/// "Anatomy and Physiology 2" -> "anatomy and physiology"; a name with no
/// trailing number or roman numeral is returned as it is, lower case.
String _baseName(String name) => name
    .trim()
    .toLowerCase()
    .replaceFirst(RegExp(r'\s+([0-9]+|[ivx]+)$'), '');

/// The same subject one stage earlier ("Anatomy and Physiology I" for "... II"),
/// on the same programme: the latest earlier subject with the same base name.
/// Null for a subject that does not repeat.
Subject? previousStageOf(Subject subject, Iterable<Subject> all) {
  final base = _baseName(subject.name);
  Subject? best;
  for (final s in all) {
    if (s.id == subject.id ||
        s.programType != subject.programType ||
        _baseName(s.name) != base) {
      continue;
    }
    final earlier = s.year < subject.year ||
        (s.year == subject.year && s.semester < subject.semester);
    if (!earlier) continue;
    if (best == null ||
        s.year > best.year ||
        (s.year == best.year && s.semester > best.semester)) {
      best = s;
    }
  }
  return best;
}
