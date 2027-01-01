import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/utils/admission_number.dart';
import '../../core/utils/class_catalogue.dart';
import 'coursework_settings.dart';

part 'coursework_sheet_tutor_mark.dart';
part 'coursework_sheet_mark_progress.dart';
part 'coursework_sheet_read.dart';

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
          DocumentSnapshot<Map<String, dynamic>> doc) =>
      _sheetFromFirestore(doc);
}
