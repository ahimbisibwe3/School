import 'admission.dart';

/// What an applicant typed, as the Worker returns it for their own copy.
class ApplicantCopy {
  final Map<String, dynamic> data;
  const ApplicantCopy(this.data);

  String text(String key) => data[key] as String? ?? '';

  List<({String subject, String grade})> get grades => [
        for (final g in (data['grades'] as List?) ?? const [])
          (subject: g['subject'] as String, grade: g['grade'] as String),
      ];

  int get documents => (data['documents'] as num?)?.toInt() ?? 0;
}

/// Rows for the applicant's PDF copy of their application: the one made right
/// after submitting and the one downloaded later from the status screen.
List<(String, String)> applicationPdfRows({
  required String reference,
  required String intake,
  required List<String> programmes,
  required String fullName,
  required String gender,
  required String dateOfBirth,
  required String phone,
  String email = '',
  required String sponsorName,
  required String sponsorPhone,
  required String previousSchool,
  required String indexNumber,
  required List<({String subject, String grade})> grades,
  required int documents,
  required String method,
  String transactionId = '',
  required String note,
}) =>
    [
      ('Reference number', reference),
      ('Intake', intakeTitle(intake)),
      for (var i = 0; i < programmes.length; i++)
        ('Choice ${i + 1}', programmeLabel(programmes[i])),
      ('Applicant', ''),
      ('Full name', fullName),
      ('Gender', gender == 'female' ? 'Female' : 'Male'),
      ('Date of birth', dateOfBirth),
      ('Phone', phone),
      if (email.isNotEmpty) ('Email', email),
      ('Parent or guardian', '$sponsorName, $sponsorPhone'),
      ('Education', ''),
      ('Previous school', previousSchool),
      ('UNEB index number', indexNumber),
      for (final g in grades) (g.subject, g.grade),
      ('Documents attached', '$documents'),
      ('Application fee', ''),
      ('Method', methodLabel(method)),
      if (transactionId.isNotEmpty) ('Transaction ID', transactionId),
      ('Note', note),
    ];

const notAReceipt = 'This is not a receipt. A receipt is available once the '
    'school has confirmed the payment.';
