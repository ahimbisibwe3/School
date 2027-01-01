part of 'student_entry.dart';

extension StudentEntryProgramType on StudentEntry {
  ProgramType? get programType =>
      student?.programType ?? (fees.isEmpty ? null : fees.first.programType);

  ProgramSeries? get series {
    final type = programType;
    return type == null ? null : ProgramSeries.of(type);
  }

  /// Null when the student has no set (older students, or no record).
  num? get setNumber => student?.setNumber;

  StudentStatus? get status => student?.status;

  /// The student's own year, from the student record when there is one.
  int? get year => student?.year ?? _latestFee?.year;

  int? get semester => student?.semester ?? _latestFee?.semester;

  /// The fee record of [year] and [semester], else null.
  StudentFee? feeFor(int year, int semester) {
    for (final fee in fees) {
      if (fee.year == year && fee.semester == semester) return fee;
    }
    return null;
  }

  /// The fee record shown by default: the student's current semester, else
  /// the newest one on file.
  StudentFee? get currentFee {
    final y = student?.year;
    final s = student?.semester;
    if (y != null && s != null) {
      final exact = feeFor(y, s);
      if (exact != null) return exact;
    }
    return _latestFee;
  }

  /// The tuition status of the current semester: from the fee record when the
  /// viewer can read fees, else from the amount-free summary.
  FeeStatus? get currentFeeStatus {
    final fee = currentFee;
    if (fee != null) return fee.status;
    if (statusSummary.isEmpty) return null;
    final y = student?.year;
    final sem = student?.semester;
    String? name = y != null && sem != null ? statusSummary['Y${y}S$sem'] : null;
    if (name == null) {
      final newest = statusSummary.keys.toList()..sort();
      name = statusSummary[newest.last];
    }
    for (final status in FeeStatus.values) {
      if (status.name == name) return status;
    }
    return null;
  }

  /// The key of this person's shared bio and contact records: the bio key of
  /// the admission number, else the payment code.
  String get sharedKey =>
      admissionNumber.isNotEmpty ? AdmissionNumber.bioKey(admissionNumber) : paymentNumber;
}
