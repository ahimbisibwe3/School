import '../../core/constants/academic_structure.dart';
import 'circular_class.dart';

/// The class blocks that can apply to a student, best first. A circular
/// announces the next semester, so the class he moves up to comes first; a
/// student in the last semester falls back to the class he is in. The Worker
/// does not repeat this: it reads the class key stored on the issued copy.
List<String> circularKeysFor(ProgramType type, int year, int semester) {
  final track = kTrackDefinitions[type];
  final counts = track?.semestersPerYear;
  final own = CircularClass.keyFor(type, year, semester);
  if (track == null || counts == null) return [own];
  final inYear = counts[year];
  if (inYear == null) return [own];
  String? next;
  if (semester < inYear) {
    next = CircularClass.keyFor(type, year, semester + 1);
  } else if (year < track.totalYears) {
    next = CircularClass.keyFor(type, year + 1, 1);
  }
  return [if (next != null) next, own];
}
