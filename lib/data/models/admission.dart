import '../../core/constants/academic_structure.dart';
import 'admission_copy.dart';
import 'circular_requirement.dart';
import 'fee_line.dart';

part 'admission_payment_details.dart';
part 'admission_letter.dart';
part 'admission_application_state.dart';
part 'admission_record.dart';

/// Applying for admission: what the form holds and what the Worker answers.
/// The checks match worker/src/admissions_form.js; the Worker has the last
/// word.

const List<String> kCoreSubjects = [
  'Biology', 'Chemistry', 'Physics', 'Mathematics', 'English',
];

/// UNEB letters and the older D1 to F9.
const List<String> kGrades = [
  'A', 'B', 'C', 'D', 'E', 'F', 'O',
  'D1', 'D2', 'C3', 'C4', 'C5', 'C6', 'P7', 'P8', 'F9',
];

const int kApplicantMinAge = 15;
const int kApplicantMaxAge = 70;

/// What an applicant needs to get in, as the school's website says it.
String entryRequirement(ProgramType track) {
  switch (track) {
    case ProgramType.certificateMidwifery:
    case ProgramType.certificateNursing:
      return 'UCE science passes';
    case ProgramType.diplomaDirectMidwifery:
    case ProgramType.diplomaDirectNursing:
      return 'UACE principal pass in Biology';
    case ProgramType.diplomaExtensionMidwifery:
    case ProgramType.diplomaExtensionNursing:
      return 'UNMC registration and 2 years of practice';
  }
}

String programmeLabel(String name) {
  for (final track in kAllTracks) {
    if (track.type.name == name) return track.label;
  }
  return name;
}

/// `JULY27` as "July 2027 intake"; any other label is shown as it is.
String intakeTitle(String label) {
  final match = RegExp(r'^([A-Z]{3,9})-?([0-9]{2})$').firstMatch(label);
  if (match == null) return label;
  const months = [
    'January', 'February', 'March', 'April', 'May', 'June', 'July',
    'August', 'September', 'October', 'November', 'December',
  ];
  final word = match.group(1)!;
  for (final month in months) {
    if (month.toUpperCase().startsWith(word)) {
      return '$month 20${match.group(2)} intake';
    }
  }
  return label;
}

/// 07XXXXXXXX, +256XXXXXXXXX, or another country's number with its + code.
bool isValidPhone(String input) {
  final value = input.replaceAll(RegExp(r'[\s()-]'), '');
  return RegExp(r'^0[0-9]{9}$').hasMatch(value) ||
      RegExp(r'^\+256[0-9]{9}$').hasMatch(value) ||
      RegExp(r'^\+(?!256)[1-9][0-9]{7,14}$').hasMatch(value);
}

bool isValidTransactionId(String input) => RegExp(r'^[A-Z0-9][A-Z0-9.-]{5,39}$')
    .hasMatch(input.replaceAll(RegExp(r'\s'), '').toUpperCase());

String isoDate(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

typedef AdmissionIntake = ({String id, String label});

typedef PayTo = ({String method, String number, String name});
