import 'circular_requirement.dart';
import 'fee_line.dart';

/// What the Bursar has set for one class, which admissions and fee records
/// start from: the fee lines (their sum is the semester tuition), the items to
/// bring, and whether the Registrar may send admission letters with these
/// without waiting for the Bursar to confirm each one.
class ClassSetup {
  /// Whole UGX; the sum of [lines] when there are any.
  final int tuition;
  final List<FeeLine> lines;
  final List<CircularRequirement> requirements;
  final bool autoConfirm;

  /// Extra items only new students bring (Year 1 Semester 1 classes).
  final List<CircularRequirement> newStudentItems;

  const ClassSetup({
    required this.tuition,
    this.lines = const [],
    this.requirements = const [],
    this.autoConfirm = false,
    this.newStudentItems = const [],
  });

  factory ClassSetup.fromMap(Map<String, dynamic> map) => ClassSetup(
        tuition: (map['tuition'] as num?)?.toInt() ?? 0,
        lines: [
          for (final l in map['lines'] as List? ?? const [])
            FeeLine.fromMap(Map<String, dynamic>.from(l as Map)),
        ],
        requirements: [
          for (final r in map['requirements'] as List? ?? const [])
            CircularRequirement.fromMap(Map<String, dynamic>.from(r as Map)),
        ],
        autoConfirm: map['autoConfirm'] as bool? ?? false,
        newStudentItems: [
          for (final r in map['newStudentItems'] as List? ?? const [])
            CircularRequirement.fromMap(Map<String, dynamic>.from(r as Map)),
        ],
      );

  /// The lines to show: those saved, or one "Tuition" line for a class saved
  /// before lines existed.
  List<FeeLine> get shownLines => lines.isNotEmpty
      ? lines
      : [FeeLine(name: 'Tuition', amount: tuition)];

  /// The sum of [lines].
  static int sum(List<FeeLine> lines) =>
      lines.fold(0, (total, l) => total + l.amount);

  /// What is wrong with the lines and items, in plain words; null if nothing.
  static String? problem(
    List<FeeLine> lines,
    List<CircularRequirement> requirements,
  ) {
    if (lines.isEmpty || lines.length > 30) {
      return 'Add between 1 and 30 fee lines.';
    }
    final names = <String>{};
    for (final l in lines) {
      final name = l.name.trim();
      if (name.isEmpty || name.length > 60) {
        return 'Every fee line needs a name of up to 60 letters.';
      }
      if (l.amount <= 0) return 'Every fee line needs an amount in shillings.';
      if (!names.add(name.toLowerCase())) {
        return 'Two fee lines are both called "$name".';
      }
    }
    final total = sum(lines);
    if (total <= 0 || total > 1000000000) {
      return 'The total must be between 1 and 1,000,000,000 shillings.';
    }
    if (requirements.length > 60) return 'At most 60 requirements.';
    final items = <String>{};
    for (final r in requirements) {
      if (r.key.isNotEmpty && !items.add(r.key)) {
        return '"${r.name.trim()}" is listed twice. Keep one item and give '
            'the kinds in its name, for example "Reams (white moon or ruled)".';
      }
      if (r.name.trim().isEmpty || r.name.trim().length > 60) {
        return 'Every requirement needs a name of up to 60 letters.';
      }
      if (r.quantity.trim().isEmpty || r.quantity.trim().length > 40) {
        return 'Every requirement needs a quantity, such as "2 boxes".';
      }
    }
    return null;
  }
}
