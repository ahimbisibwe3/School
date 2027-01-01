part of 'student_draft_screen.dart';

/// Opens one student's circular as an editable draft. Returns the edited
/// draft, or null if the Bursar goes back without saving.
Future<StudentDraft?> editStudentDraft(
  BuildContext context, {
  required String studentName,
  required String semester,
  required String paymentNumber,
  required StudentDraft draft,
  BalanceSuggestion? suggestion,
  bool correcting = false,
}) => Navigator.of(context).push<StudentDraft>(
  MaterialPageRoute(
    builder: (_) => StudentDraftScreen(
      studentName: studentName,
      semester: semester,
      paymentNumber: paymentNumber,
      draft: draft,
      suggestion: suggestion,
      correcting: correcting,
    ),
  ),
);

class StudentDraftScreen extends StatefulWidget {
  final String studentName;
  final String semester;
  final String paymentNumber;
  final StudentDraft draft;

  /// Offered tuition and requirements behind, shown as a suggestion.
  final BalanceSuggestion? suggestion;
  final bool correcting;

  const StudentDraftScreen({
    super.key,
    required this.studentName,
    required this.semester,
    required this.paymentNumber,
    required this.draft,
    this.suggestion,
    this.correcting = false,
  });

  @override
  State<StudentDraftScreen> createState() => _StudentDraftScreenState();
}
