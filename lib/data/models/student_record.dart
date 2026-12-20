import 'package:cloud_firestore/cloud_firestore.dart';
import '../../core/constants/academic_structure.dart';
import 'student_status.dart';

part 'student_record_is_active.dart';

/// Admission record, created by the Registrar. ACADEMIC DATA ONLY: never add
/// fee data here, since it is readable by student number alone. `studentNumber` is kept
/// unparsed.
class StudentRecord {
  final String id;
  final String studentNumber;
  final String name;
  final ProgramType programType;
  final int year;
  final int semester;
  final StudentStatus status;
  final DateTime admittedAt;

  /// UHPAB letter reference; only for [StudentStatus.transferredOut].
  final String? transferLetter;

  /// Why, and for how many semesters; only for [StudentStatus.onLeave].
  final String? leaveReason;
  final int? leaveSemesters;

  /// The admission intake label (e.g. `JULY26`); null for students admitted
  /// before intakes existed.
  final String? intake;

  /// The set within the track's series, typed by the Registrar or secretary.
  /// A number, since a pushback makes it x.5 (15 becomes 15.5).
  final num? setNumber;

  /// The number UHPAB issues later; separate from [studentNumber].
  final String? uhpabNsin;

  /// Shared by all of one person's records: a pushback or a return from leave
  /// gives a new record and a new student number, and this stays. A new
  /// person's is their first record's ID. Null on a record made before this
  /// existed; use [personKey].
  final String? personId;

  /// On a record made by a re-entry: the record it replaces.
  final String? reentryOf;

  /// On a record that was re-entered: the student number the person has now,
  /// so the old number still leads somewhere.
  final String? movedTo;

  /// The record that took its place, with [movedTo].
  final String? movedToId;

  const StudentRecord({
    required this.id,
    required this.studentNumber,
    required this.name,
    required this.programType,
    required this.year,
    required this.semester,
    required this.status,
    required this.admittedAt,
    this.transferLetter,
    this.leaveReason,
    this.leaveSemesters,
    this.intake,
    this.setNumber,
    this.uhpabNsin,
    this.personId,
    this.reentryOf,
    this.movedTo,
    this.movedToId,
  });

  /// Who this record is about, across student numbers.
  String get personKey => personId ?? id;

  /// May sign in and take part in classes (see [StudentStatus.isEnrolled]).
  bool get isEnrolled => status.isEnrolled;

  /// Only these fields are read; see above.
  static const _knownFields = {
    'studentNumber',
    'name',
    'programType',
    'year',
    'semester',
    'status',
    'admittedAt',
    'transferLetter',
    'leaveReason',
    'leaveSemesters',
    'intake',
    'setNumber',
    'uhpabNsin',
    'personId',
    'reentryOf',
    'movedTo',
    'movedToId',
    // Written by the Worker when it moves the student up a semester.
    'rolledFor',
  };

  factory StudentRecord.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data()!;

    // Fail loudly on unknown fields, in case private data leaked into
    // `students`.
    final unexpected = data.keys.toSet().difference(_knownFields);
    assert(
      unexpected.isEmpty,
      'StudentRecord.fromFirestore found unexpected field(s) on a '
      'students document: $unexpected. This model must only ever contain '
      'academic data — if this is Bursar/fees data, it belongs in a '
      'separate collection, not here. See this class\'s doc comment.',
    );

    return StudentRecord(
      id: doc.id,
      studentNumber: data['studentNumber'] as String,
      name: data['name'] as String,
      programType: ProgramType.values.byName(data['programType'] as String),
      year: data['year'] as int,
      semester: data['semester'] as int,
      status: StudentStatus.parse(data['status'] as String?),
      admittedAt: (data['admittedAt'] as Timestamp).toDate(),
      transferLetter: data['transferLetter'] as String?,
      leaveReason: data['leaveReason'] as String?,
      leaveSemesters: (data['leaveSemesters'] as num?)?.toInt(),
      intake: data['intake'] as String?,
      setNumber: data['setNumber'] as num?,
      uhpabNsin: data['uhpabNsin'] as String?,
      personId: data['personId'] as String?,
      reentryOf: data['reentryOf'] as String?,
      movedTo: data['movedTo'] as String?,
      movedToId: data['movedToId'] as String?,
    );
  }
}
