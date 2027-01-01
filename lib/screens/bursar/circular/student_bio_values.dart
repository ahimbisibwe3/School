import '../../../core/errors/app_failure.dart';
import '../../../core/utils/admission_number.dart';
import '../../../data/models/student_fee.dart';
import '../../../data/repositories/bursar_profile_repository.dart';
import '../../../data/repositories/student_bio_repository.dart';
import '../../../data/repositories/student_contact_repository.dart';

/// Every detail a student's circular can show, by the field names of
/// `Circular.bioFields`, read from the Registrar's records (or what this
/// phone kept of them when offline). A detail that cannot be read is empty.
Future<Map<String, String>> loadStudentBioValues(StudentFee fee) async {
  final key = fee.admissionNumber.isNotEmpty
      ? AdmissionNumber.bioKey(fee.admissionNumber)
      : fee.paymentNumber;
  var bio = <String, String>{};
  var parent = '';
  var phone = '';
  var set = '';
  try {
    bio = await StudentBioRepository().load(key);
    final contact = await StudentContactRepository().load(key);
    parent = contact.guardianName;
    phone = contact.phone;
    // The set the Registrar holds, from the Bursar's own copy of it.
    final n = (await BursarProfileRepository().load(key))?['setNumber'];
    if (n is num) set = n == n.truncate() ? '${n.truncate()}' : '$n';
  } on AppFailure {
    // Not readable now: those rows start empty and the Bursar can type them.
  }
  return {
    'name': fee.name,
    'admissionNumber': fee.admissionNumber,
    'paymentCode': fee.paymentNumber,
    'parent': parent,
    'district': bio['district'] ?? '',
    'dateOfBirth': bio['dateOfBirth'] ?? '',
    'phone': phone,
    'setNumber': set,
    'schools': [bio['primarySchool'] ?? '', bio['secondarySchool'] ?? '']
        .where((s) => s.isNotEmpty)
        .join('; '),
  };
}
