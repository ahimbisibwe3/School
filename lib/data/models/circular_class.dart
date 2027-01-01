import '../../core/constants/academic_structure.dart';
import 'circular_plan.dart';
import 'circular_requirement.dart';
import 'fee_line.dart';

part 'circular_class_check.dart';

/// One class's block of a circular: fee lines, payment plan and requirements.
/// A class is track + year + semester, the same key as `class_tuition`.
class CircularClass {
  final ProgramType programType;
  final int year;
  final int semester;

  /// The printed heading, for example "DNE/DME (1:2)".
  final String label;
  final List<FeeLine> lines;
  final CircularPlan plan;
  final List<CircularRequirement> requirements;

  /// The `total` as stored; null for a block not read from the database.
  final int? savedTotal;

  const CircularClass({
    required this.programType,
    required this.year,
    required this.semester,
    required this.label,
    required this.lines,
    required this.plan,
    this.requirements = const [],
    this.savedTotal,
  });

  static String keyFor(ProgramType type, int year, int semester) =>
      '${type.name}_Y${year}S$semester';

  /// The class a key names, or null if it is not a class key.
  static ({ProgramType type, int year, int semester})? parseKey(String key) {
    final m = RegExp(r'^(\w+)_Y([1-3])S([1-2])$').firstMatch(key);
    final type = m == null ? null : ProgramType.values.asNameMap()[m[1]];
    if (m == null || type == null) return null;
    return (type: type, year: int.parse(m[2]!), semester: int.parse(m[3]!));
  }

  /// A heading to start from, such as "Diploma Extension – Nursing (1:2)".
  static String defaultLabel(ProgramType type, int year, int semester) {
    final text = '${kTrackDefinitions[type]!.label} ($year:$semester)';
    return text.length <= 40 ? text : text.substring(0, 40);
  }

  String get classKey => keyFor(programType, year, semester);

  /// What the student is charged: the sum of the lines.
  int get total => lines.fold(0, (sum, line) => sum + line.amount);

  factory CircularClass.fromMap(Map<String, dynamic> map) => CircularClass(
        programType: ProgramType.values.byName(map['programType'] as String),
        year: map['year'] as int,
        semester: map['semester'] as int,
        label: map['label'] as String? ?? '',
        lines: [
          for (final l in map['lines'] as List? ?? const [])
            FeeLine.fromMap(Map<String, dynamic>.from(l as Map)),
        ],
        plan: CircularPlan.fromMap(
          Map<String, dynamic>.from(map['plan'] as Map? ?? const {}),
        ),
        requirements: [
          for (final r in map['requirements'] as List? ?? const [])
            CircularRequirement.fromMap(Map<String, dynamic>.from(r as Map)),
        ],
        savedTotal: (map['total'] as num?)?.toInt(),
      );

  /// What is written, without the stamp. `total` is always the line sum.
  Map<String, dynamic> toMap() => {
        'programType': programType.name,
        'year': year,
        'semester': semester,
        'label': label,
        'lines': [for (final l in lines) l.toMap()],
        'total': total,
        'plan': plan.toMap(),
        'requirements': [for (final r in requirements) r.toMap()],
      };

  /// The same lines, plan and requirements for another class. The heading
  /// starts as that class's default; the caller edits the differences.
  CircularClass copiedTo(ProgramType type, int year, int semester) =>
      CircularClass(
        programType: type,
        year: year,
        semester: semester,
        label: defaultLabel(type, year, semester),
        lines: lines,
        plan: plan,
        requirements: requirements,
      );
}
