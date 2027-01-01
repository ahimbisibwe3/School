part of 'circular.dart';

enum CircularStatus { draft, published }

/// Who a circular is for. A class or a set is the common case; one student is
/// for a special case.
enum CircularScope {
  schoolClass('class', 'Class'),
  classSet('set', 'Set'),
  student('student', 'Student');

  final String key;
  final String label;
  const CircularScope(this.key, this.label);

  static CircularScope fromKey(String? key) => values.firstWhere(
        (s) => s.key == key,
        orElse: () => CircularScope.schoolClass,
      );
}
