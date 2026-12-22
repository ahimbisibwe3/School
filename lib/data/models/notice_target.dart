import '../../core/constants/academic_structure.dart';

/// A student a custom-position staff member can send a notice to. Name and
/// class/set only: nothing else about a student reaches them.
class NoticeTarget {
  final String id;
  final String name;
  final ProgramType programme;
  final int year;

  /// A number; x.5 after a pushback. Null before the Registrar sets it.
  final num? setNumber;

  const NoticeTarget({
    required this.id,
    required this.name,
    required this.programme,
    required this.year,
    this.setNumber,
  });

  /// Null for a row the app does not understand, so it is left out.
  static NoticeTarget? fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final name = json['name'];
    final year = json['year'];
    final programme = ProgramType.values
        .where((p) => p.name == json['programme'])
        .firstOrNull;
    if (id is! String || name is! String || year is! num || programme == null) {
      return null;
    }
    final set = json['setNumber'];
    return NoticeTarget(
      id: id,
      name: name,
      programme: programme,
      year: year.toInt(),
      setNumber: set is num ? set : null,
    );
  }

  static String programmeLabel(ProgramType p) =>
      kTrackDefinitions[p]?.label ?? p.name;

  static String setLabel(num n) =>
      n == n.truncate() ? '${n.truncate()}' : '$n';

  String get classLabel => '${programmeLabel(programme)}, year $year';

  /// What the student's line shows under the name.
  String get subtitle =>
      setNumber == null ? classLabel : '$classLabel · set ${setLabel(setNumber!)}';
}

/// What the sender chose. The Worker checks it again.
class NoticeScope {
  final String kind;
  final ProgramType? programme;
  final int? year;
  final num? setNumber;
  final String? studentId;

  const NoticeScope.classOf(ProgramType this.programme, int this.year)
      : kind = 'class',
        setNumber = null,
        studentId = null;

  const NoticeScope.setOf(ProgramType this.programme, num this.setNumber)
      : kind = 'set',
        year = null,
        studentId = null;

  const NoticeScope.student(String this.studentId)
      : kind = 'student',
        programme = null,
        year = null,
        setNumber = null;

  Map<String, Object> toJson() => {
        'kind': kind,
        if (programme != null) 'programme': programme!.name,
        if (year != null) 'year': year!,
        if (setNumber != null) 'setNumber': setNumber!,
        if (studentId != null) 'studentId': studentId!,
      };
}
