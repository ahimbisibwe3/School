part of 'student_contact_dialog.dart';

class StudentContactDialog extends StatefulWidget {
  final StudentContactRepository repository;
  final String sharedKey;
  final String name;
  final Office office;
  final StudentContact initial;

  const StudentContactDialog({
    super.key,
    required this.repository,
    required this.sharedKey,
    required this.name,
    required this.office,
    required this.initial,
  });

  @override
  State<StudentContactDialog> createState() => _StudentContactDialogState();
}
