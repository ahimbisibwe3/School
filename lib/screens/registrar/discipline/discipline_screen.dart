import 'package:material_ui/material_ui.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/utils/staff_access.dart';
import '../../../data/models/discipline_case.dart';
import '../../../data/models/student_record.dart';
import '../../../data/repositories/discipline_repository.dart';
import '../../../widgets/common/app_error_display.dart';
import '../../../widgets/common/app_loading_indicator.dart';
import '../../../widgets/discipline/case_card.dart';
import 'case_dialog.dart';

/// One student's disciplinary cases.
class DisciplineScreen extends StatefulWidget {
  final StudentRecord student;
  const DisciplineScreen({super.key, required this.student});

  @override
  State<DisciplineScreen> createState() => _DisciplineScreenState();
}

class _DisciplineScreenState extends State<DisciplineScreen> {
  final _repository = DisciplineRepository();
  late final _cases = _repository.watch(widget.student.admissionNumber);

  /// The dialog saves, so that nothing typed is lost if saving fails.
  Future<void> _edit([DisciplineCase? item]) async {
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => CaseDialog(
        repository: _repository,
        admissionNumber: widget.student.admissionNumber,
        item: item,
      ),
    );
    if (saved == true && mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Case saved.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    // The Principal and Deputy view; they report from Discipline reports.
    final canEdit = StaffAccess.of(context).canEditCases;
    return Scaffold(
      appBar: AppBar(title: const Text('Disciplinary cases')),
      floatingActionButton: !canEdit ? null : FloatingActionButton.extended(
        onPressed: _edit,
        icon: const Icon(Icons.add),
        label: const Text('Record a case'),
      ),
      body: StreamBuilder<List<DisciplineCase>>(
        stream: _cases,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const AppErrorDisplay(
              failure: CourseworkFailure(
                'Could not load the cases. Check your connection and '
                'permissions.',
              ),
            );
          }
          final cases = snapshot.data;
          if (cases == null) return const AppLoadingIndicator();
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
            children: [
              Text(
                '${widget.student.name} · ${widget.student.admissionNumber}',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              if (cases.isEmpty) const Text('No cases recorded.'),
              for (final item in cases)
                CaseCard(
                  item: item,
                  staff: true,
                  onTap: canEdit ? () => _edit(item) : null,
                ),
            ],
          );
        },
      ),
    );
  }
}
