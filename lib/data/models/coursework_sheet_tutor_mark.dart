part of 'coursework_sheet.dart';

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
