part of 'student_record.dart';

/// Only these fields are read; see the StudentRecord doc comment.
const _studentKnownFields = {
  'admissionNumber',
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
  'htin',
  'personId',
  'reentryOf',
  'movedTo',
  'movedToId',
  'archivedReason',
  'archivedFrom',
  'archivedAt',
  'archivedBy',
  'suspension',
  // Written by the Worker when it moves the student up a semester.
  'rolledFor',
};

StudentRecord _studentFromFirestore(
  DocumentSnapshot<Map<String, dynamic>> doc,
) {
    final data = doc.data()!;

    // Fail loudly on unknown fields, in case private data leaked into
    // `students`.
    final unexpected = data.keys.toSet().difference(_studentKnownFields);
    assert(
      unexpected.isEmpty,
      'StudentRecord.fromFirestore found unexpected field(s) on a '
      'students document: $unexpected. This model must only ever contain '
      'academic data — if this is Bursar/fees data, it belongs in a '
      'separate collection, not here. See this class\'s doc comment.',
    );

    return StudentRecord(
      id: doc.id,
      admissionNumber: data['admissionNumber'] as String,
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
      htin: data['htin'] as String?,
      personId: data['personId'] as String?,
      reentryOf: data['reentryOf'] as String?,
      movedTo: data['movedTo'] as String?,
      movedToId: data['movedToId'] as String?,
      archivedReason: data['archivedReason'] as String?,
      archivedFrom: data['archivedFrom'] as String?,
      archivedAt: (data['archivedAt'] as Timestamp?)?.toDate(),
      archivedBy: data['archivedBy'] as String?,
      suspension: Suspension.fromMap(data['suspension']),
    );
}

Map<String, Object?> _studentArchiveFields(
  String uid,
  String reason,
  StudentStatus from,
) =>
      {
        'archivedReason': reason.length > 500 ? reason.substring(0, 500) : reason,
        'archivedFrom': from.name,
        'archivedAt': FieldValue.serverTimestamp(),
        'archivedBy': uid,
      };
