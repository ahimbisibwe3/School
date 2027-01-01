part of 'case_dialog.dart';

class CaseDialog extends StatefulWidget {
  final DisciplineRepository repository;
  final String admissionNumber;

  /// The case being changed, or null for a new one.
  final DisciplineCase? item;

  const CaseDialog({super.key, 
    required this.repository,
    required this.admissionNumber,
    required this.item,
  });

  @override
  State<CaseDialog> createState() => _CaseDialogState();
}
