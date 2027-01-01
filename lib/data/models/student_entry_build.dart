part of 'student_entry.dart';

List<StudentEntry> _buildEntries(
  List<StudentRecord> students,
  List<StudentFee> fees,
  Map<String, StudentContact> contacts,
  Map<String, FeeSummary> feeStatuses,
) {
    final byNumber = <String, List<StudentFee>>{};
    final byPayment = <String, List<StudentFee>>{};
    for (final fee in fees) {
      if (fee.admissionNumber.isNotEmpty) {
        (byNumber[fee.admissionNumber] ??= []).add(fee);
      } else {
        (byPayment[fee.paymentNumber] ??= []).add(fee);
      }
    }

    final entries = <StudentEntry>[];
    final used = <String>{};
    StudentContact contactFor(String number, String payment) =>
        contacts[number.isEmpty ? payment : AdmissionNumber.bioKey(number)] ??
        contacts[payment] ??
        StudentContact.empty;

    for (final student in students) {
      final own = byNumber[student.admissionNumber] ?? const <StudentFee>[];
      used.add(student.admissionNumber);
      final payment = own.isEmpty ? '' : own.first.paymentNumber;
      final summary = feeStatuses[AdmissionNumber.bioKey(student.admissionNumber)];
      entries.add(StudentEntry(
        student: student,
        name: student.name,
        admissionNumber: student.admissionNumber,
        paymentNumber: payment,
        contact: contactFor(student.admissionNumber, payment),
        fees: own,
        statusSummary: summary?.statuses ?? const {},
      ));
    }
    // Fee records whose admission number matches no student record.
    byNumber.forEach((number, own) {
      if (used.contains(number)) return;
      entries.add(StudentEntry(
        student: null,
        name: own.first.name,
        admissionNumber: number,
        paymentNumber: own.first.paymentNumber,
        contact: contactFor(number, own.first.paymentNumber),
        fees: own,
      ));
    });
    // Fee records with no admission number yet.
    byPayment.forEach((payment, own) {
      entries.add(StudentEntry(
        student: null,
        name: own.first.name,
        admissionNumber: '',
        paymentNumber: payment,
        contact: contactFor('', payment),
        fees: own,
      ));
    });
    return entries;
}
