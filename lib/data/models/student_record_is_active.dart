part of 'student_record.dart';

extension StudentRecordIsActive on StudentRecord {
  bool get isActive => status == StudentStatus.active;

  Map<String, dynamic> toFirestore() {
    return {
      'admissionNumber': admissionNumber,
      'name': name,
      'programType': programType.name,
      'year': year,
      'semester': semester,
      'status': status.name,
      'admittedAt': Timestamp.fromDate(admittedAt),
      if (transferLetter != null) 'transferLetter': transferLetter,
      if (leaveReason != null) 'leaveReason': leaveReason,
      if (leaveSemesters != null) 'leaveSemesters': leaveSemesters,
      if (intake != null) 'intake': intake,
      if (setNumber != null) 'setNumber': setNumber,
      if (htin != null) 'htin': htin,
      if (personId != null) 'personId': personId,
      if (reentryOf != null) 'reentryOf': reentryOf,
      if (movedTo != null) 'movedTo': movedTo,
      if (movedToId != null) 'movedToId': movedToId,
    };
  }
}
