import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/utils/admission_number.dart';
import '../../core/utils/class_catalogue.dart';
import 'coursework_settings.dart';

/// One student on a marking sheet.
class SheetStudent {
  final String admissionNumber;
  final String name;
  const SheetStudent(this.admissionNumber, this.name);
}

/// The class a subject is marked for: a subject and a set. It carries the
/// student list, since tutors cannot read the students themselves.
class CourseworkSheet {
  final String id;
  final String subjectId;
  final String subjectName;
  final String programType;
  final int year;
  final int semester;
  final num setNumber;
  final List<SheetStudent> roster;
  final List<CourseworkComponent> components;

  const CourseworkSheet({
    required this.id,
    required this.subjectId,
    required this.subjectName,
    required this.programType,
    required this.year,
    required this.semester,
    required this.setNumber,
    required this.roster,
    required this.components,
  });

  /// `{subjectId}_{set}`; a retake set such as 24.5 becomes `24_5`.
  static String idFor(String subjectId, num setNumber) =>
      '${subjectId}_${setLabel(setNumber).replaceAll('.', '_')}';

  /// The mark document of one student on this sheet.
  static String markId(String subjectId, String admissionNumber) =>
      '${subjectId}_${AdmissionNumber.bioKey(admissionNumber)}';

  String get title => '$subjectName · Set ${setLabel(setNumber)}';

  /// The same students and parts, so a rewrite can be skipped.
  bool sameContentAs(CourseworkSheet other) =>
      subjectName == other.subjectName &&
      roster.length == other.roster.length &&
      [for (final s in roster) '${s.admissionNumber}|${s.name}'].join(';') ==
          [for (final s in other.roster) '${s.admissionNumber}|${s.name}']
              .join(';') &&
      components.map((c) => '${c.key}|${c.label}|${c.max}').join(';') ==
          other.components.map((c) => '${c.key}|${c.label}|${c.max}').join(';');

  Map<String, Object> toMap() => {
        'subjectId': subjectId,
        'subjectName': subjectName,
        'programType': programType,
        'year': year,
        'semester': semester,
        'setNumber': setNumber == setNumber.truncate() ? setNumber.toInt() : setNumber,
        'setKey': setLabel(setNumber).replaceAll('.', '_'),
        'roster': [
          for (final s in roster)
            {'admissionNumber': s.admissionNumber, 'name': s.name},
        ],
        'admissionNumbers': [for (final s in roster) s.admissionNumber],
        'components': [for (final c in components) c.toMap()],
      };

  factory CourseworkSheet.fromFirestore(
      DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data()!;
    return CourseworkSheet(
      id: doc.id,
      subjectId: d['subjectId'] as String,
      subjectName: d['subjectName'] as String,
      programType: d['programType'] as String,
      year: d['year'] as int,
      semester: d['semester'] as int,
      setNumber: d['setNumber'] as num,
      roster: [
        for (final r in (d['roster'] as List? ?? const []))
          if (r is Map)
            SheetStudent(r['admissionNumber'] as String, r['name'] as String),
      ],
      components: [
        for (final c in (d['components'] as List? ?? const []))
          if (c is Map) CourseworkComponent.fromMap(c),
      ],
    );
  }
}

enum MarkStatus {
  draft,
  submitted,
  returned,
  accepted;

  static MarkStatus of(Object? value) => MarkStatus.values.firstWhere(
        (s) => s.name == value,
        orElse: () => MarkStatus.draft,
      );

  /// The tutor may still change the marks.
  bool get tutorCanEdit => this == draft || this == returned;
}

/// A tutor's marks for one student in one subject.
class TutorMark {
  final String admissionNumber;
  final String subjectId;
  final String sheet;
  final Map<String, double> marks;
  final MarkStatus status;
  final String note;
  final String tutorId;

  const TutorMark({
    required this.admissionNumber,
    required this.subjectId,
    required this.sheet,
    required this.marks,
    required this.status,
    this.note = '',
    this.tutorId = '',
  });

  factory TutorMark.fromMap(Map<String, dynamic> d) => TutorMark(
        admissionNumber: d['admissionNumber'] as String,
        subjectId: d['subjectId'] as String,
        sheet: d['sheet'] as String,
        marks: {
          if (d['marks'] is Map)
            for (final e in (d['marks'] as Map).entries)
              if (e.value is num) e.key as String: (e.value as num).toDouble(),
        },
        status: MarkStatus.of(d['status']),
        note: d['note'] as String? ?? '',
        tutorId: d['tutorId'] as String? ?? '',
      );

  Map<String, Object> toMap() => {
        'admissionNumber': admissionNumber,
        'subjectId': subjectId,
        'sheet': sheet,
        'tutorId': tutorId,
        'marks': marks,
        'status': status.name,
        'note': note,
      };
}

/// How far the marking of one sheet has got.
class MarkProgress {
  final int total;
  final int draft;
  final int submitted;
  final int returned;
  final int accepted;

  const MarkProgress({
    required this.total,
    this.draft = 0,
    this.submitted = 0,
    this.returned = 0,
    this.accepted = 0,
  });

  factory MarkProgress.of(CourseworkSheet sheet, Map<String, TutorMark> marks) {
    var draft = 0, submitted = 0, returned = 0, accepted = 0;
    for (final s in sheet.roster) {
      switch (marks[s.admissionNumber]?.status) {
        case MarkStatus.draft:
          draft++;
        case MarkStatus.submitted:
          submitted++;
        case MarkStatus.returned:
          returned++;
        case MarkStatus.accepted:
          accepted++;
        case null:
          break;
      }
    }
    return MarkProgress(
      total: sheet.roster.length,
      draft: draft,
      submitted: submitted,
      returned: returned,
      accepted: accepted,
    );
  }

  /// Students the tutor has not sent yet (not started, draft or sent back).
  int get waitingOnTutor => total - submitted - accepted;

  /// Everything is with the Registrar or done.
  bool get tutorDone => total > 0 && waitingOnTutor == 0;

  String get line {
    final parts = [
      '${submitted + accepted} of $total sent',
      if (returned > 0) '$returned sent back',
      if (accepted > 0) '$accepted taken',
    ];
    return parts.join(' · ');
  }
}
