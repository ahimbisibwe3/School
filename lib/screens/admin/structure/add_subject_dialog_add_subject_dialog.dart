part of 'add_subject_dialog.dart';

/// Adds a subject to a chosen class. Opened from the side drawer.
class AddSubjectDialog extends StatefulWidget {
  final StructureRepository repository;
  final ProgramType track;
  final int year;
  final int semester;

  const AddSubjectDialog({super.key, 
    required this.repository,
    required this.track,
    required this.year,
    required this.semester,
  });

  @override
  State<AddSubjectDialog> createState() => _AddSubjectDialogState();
}
