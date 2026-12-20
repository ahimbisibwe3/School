/// Suggested job titles. A title grants nothing; roles do (staff_roles.dart).
const List<String> suggestedPositions = [
  'Assistant Bursar',
  'Deputy Registrar',
  'Accountant',
  'Matron',
  'Warden',
  'Chaplain',
  'Askari',
  'Librarian',
  'Lab Technician',
  'Clinical Instructor',
  'Nurse',
  'Storekeeper',
  'Cook',
  'Cleaner',
  'Driver',
  'Secretary',
  'Receptionist',
  'Records Officer',
  'ICT Officer',
  'Exam Officer',
  'Counsellor',
  'Sports Master',
  'Groundsman',
  'Maintenance Officer',
];

/// Tutor is one item in the Create account list. It has its own record behind
/// it (subjects and files), unlike the other positions.
const String tutorPosition = 'Tutor';

/// True for "tutor" typed under Other, in any case, so it takes the tutor path.
bool isTutorTitle(String title) => title.trim().toLowerCase() == 'tutor';

/// Positions matching [query], for the search box: names that start with it
/// first, then names that contain it. An empty query keeps the whole list.
List<String> filterPositions(List<String> all, String query) {
  final q = query.trim().toLowerCase();
  if (q.isEmpty) return List.of(all);
  final starts = <String>[];
  final contains = <String>[];
  for (final p in all) {
    final lower = p.toLowerCase();
    if (lower.startsWith(q)) {
      starts.add(p);
    } else if (lower.contains(q)) {
      contains.add(p);
    }
  }
  return [...starts, ...contains];
}
