part of 'student_interview_section.dart';

/// The interview of a student the Registrar registered first. The interview is
/// done on paper and marked by the administration; the Registrar or an
/// assistant ticks it passed and enters the score, the same as for an
/// applicant. Whoever may issue activation codes then gets the message that
/// gives the student the result, thanks them and carries the link to activate
/// the account.
class StudentInterviewSection extends StatefulWidget {
  final String admissionNumber;

  /// Only the Registrar and the Principal level can issue activation codes.
  final bool canSendLink;

  /// May also reset an existing account (Registrar and Principal level).
  final bool canReset;

  const StudentInterviewSection({
    super.key,
    required this.admissionNumber,
    required this.canSendLink,
    this.canReset = false,
  });

  @override
  State<StudentInterviewSection> createState() =>
      _StudentInterviewSectionState();
}
