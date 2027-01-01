/// A line of welcome for a custom position that has no role: what such a
/// person usually sends. The first matching word in the title wins, in any
/// case, so "Assistant Cook" and "cook" are alike. Any other title gets the
/// general line.
String positionWelcome(String? position) {
  final title = (position ?? '').toLowerCase();
  for (final entry in _lines) {
    if (entry.$1.any(title.contains)) return entry.$2;
  }
  return _general;
}

const String _general =
    'Send a notice to a class, a set or one student, or post to the Public '
    'Space for everyone.';

const List<(List<String>, String)> _lines = [
  (
    ['chaplain'],
    'Tell students about chapel hours, devotions and chapel duties, to a '
        'class, a set or one student.',
  ),
  (
    ['askari', 'security', 'guard'],
    'Remind students about gate rules, visiting hours and security, or '
        'notify one student, a class or a set.',
  ),
  (
    ['matron', 'warden'],
    'Send dormitory and welfare reminders to a class, a set or one student.',
  ),
  (
    ['librarian'],
    'Tell students about library hours, returns and new books, or ask one '
        'student to see you.',
  ),
  (
    ['lab'],
    'Send laboratory schedules and safety reminders to a class or a set.',
  ),
  (
    ['clinical'],
    'Send clinical practice reminders to a class or a set.',
  ),
  (
    ['nurse'],
    'Send health notices to a class, a set or one student.',
  ),
  (
    ['cook', 'kitchen', 'catering'],
    'Tell students about meal times and changes to the menu.',
  ),
  (
    ['clean', 'groundsman', 'maintenance'],
    'Tell students about cleaning rotas, work on the compound and repairs.',
  ),
  (
    ['driver', 'transport'],
    'Tell students about transport times and changes, to a class, a set or '
        'one student.',
  ),
  (
    ['store'],
    'Tell students when to collect or return items from the store.',
  ),
  (
    ['secretary', 'receptionist'],
    'Send office notices to a class, a set or one student, or ask a student '
        'to come to the office.',
  ),
  (
    ['records'],
    'Remind a class or a set about forms and documents to hand in.',
  ),
  (
    ['ict', 'computer'],
    'Tell students about computer room hours, network downtime and system '
        'changes.',
  ),
  (
    ['exam'],
    'Send examination reminders and arrangements to a class or a set.',
  ),
  (
    ['counsel'],
    'Tell students your counselling hours, or ask one student to see you. '
        'Keep private matters for face to face.',
  ),
  (
    ['sport'],
    'Tell students about training, fixtures and sports kit.',
  ),
];
