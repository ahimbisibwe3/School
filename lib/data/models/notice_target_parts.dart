part of 'notice_target.dart';

/// What a sender may choose, as the Worker answers it. Classes and sets carry
/// programme, year and set only. [students] is null for custom staff, who
/// cannot write to one student; only the Registrar and the Bursar get it.
class NoticeTargets {
  final List<({ProgramType programme, int year})> classes;
  final List<({ProgramType programme, num set})> sets;
  final List<NoticeTarget>? students;

  const NoticeTargets({
    this.classes = const [],
    this.sets = const [],
    this.students,
  });

  bool get canPickStudent => students != null;

  static ProgramType? _programme(Object? name) =>
      ProgramType.values.where((p) => p.name == name).firstOrNull;

  factory NoticeTargets.fromJson(Map<String, dynamic> json) {
    final classes = <({ProgramType programme, int year})>[];
    for (final row in (json['classes'] as List? ?? const [])) {
      if (row is! Map) continue;
      final p = _programme(row['programme']);
      final y = row['year'];
      if (p != null && y is num) classes.add((programme: p, year: y.toInt()));
    }
    final sets = <({ProgramType programme, num set})>[];
    for (final row in (json['sets'] as List? ?? const [])) {
      if (row is! Map) continue;
      final p = _programme(row['programme']);
      final n = row['setNumber'];
      if (p != null && n is num) sets.add((programme: p, set: n));
    }
    final rows = json['students'];
    return NoticeTargets(
      classes: classes,
      sets: sets,
      students: rows is List
          ? [
              for (final row in rows)
                if (row is Map<String, dynamic>) ?NoticeTarget.fromJson(row),
            ]
          : null,
    );
  }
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
