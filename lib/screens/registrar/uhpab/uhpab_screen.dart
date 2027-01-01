import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import '../../../widgets/common/app_icon.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/upload_rules.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/router/app_routes.dart';
import '../../../data/models/student_record.dart';
import '../../../data/models/uhpab.dart';
import '../../../data/repositories/semester_calendar_repository.dart';
import '../../../data/repositories/uhpab_publish_repository.dart';
import '../../../data/repositories/uhpab_repository.dart';
import '../../../providers/auth_provider.dart';
import '../../../widgets/common/app_error_display.dart';
import '../../../widgets/common/app_loading_indicator.dart';
import '../../../widgets/coursework/open_result_document.dart';

part 'uhpab_actions.dart';
part 'uhpab_screen_admission_number.dart';
part 'uhpab_screen_documents.dart';

/// UHPAB marks and documents; Registrar edits.
class UhpabScreen extends StatefulWidget {
  final StudentRecord student;
  const UhpabScreen({super.key, required this.student});

  @override
  State<UhpabScreen> createState() => _UhpabScreenState();
}

class _UhpabScreenState extends State<UhpabScreen> {
  final _repository = UhpabRepository();
  late final _results = _repository.watch(_admissionNumber);
  late final bool _canEdit =
      context.read<AuthProvider>().hasRegistrarDuty;
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final headings = Theme.of(context).textTheme.titleMedium;
    return Scaffold(
      appBar: AppBar(title: const Text('UHPAB results')),
      body: StreamBuilder<UhpabResults>(
        stream: _results,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const AppErrorDisplay(
              failure: CourseworkFailure(
                'Could not load the results. Check your connection and '
                'permissions.',
              ),
            );
          }
          final results = snapshot.data;
          if (results == null) return const AppLoadingIndicator();
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                '${widget.student.name} · $_admissionNumber',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const Text(
                'Unpaid fees hide published results from the student until '
                'the Bursar allows viewing.',
              ),
              if (_busy) const LinearProgressIndicator(),
              const SizedBox(height: 16),
              Text('Marks', style: headings),
              const Text(
                'Marks are typed on the sittings screen. Publish this '
                "student's marks below. A set, a class or the whole semester "
                'is published from Results, Publish results.',
              ),
              if (results.units.isEmpty) const Text('No marks typed.'),
              for (final unit in results.units)
                Card(
                  child: ListTile(
                    title: Text(unit.subjectName),
                    subtitle: Text(
                      'Year ${unit.year}, Semester ${unit.semester}\n'
                      '${unit.summary} · '
                      '${unit.published ? 'Published' : 'Draft'}',
                    ),
                    isThreeLine: true,
                  ),
                ),
              OutlinedButton.icon(
                onPressed: () => context.push(
                  AppRoutes.registrarUhpabSittings,
                  extra: widget.student,
                ),
                icon: const Icon(Icons.edit_note),
                label: const Text('Open UHPAB sittings'),
              ),
              if (_canEdit)
                OutlinedButton.icon(
                  onPressed: _busy ? null : _publishStudentMarks,
                  icon: const Icon(Icons.publish),
                  label: const Text("Publish this student's marks"),
                ),
              const SizedBox(height: 24),
              ..._documentRows(context, results, headings),
            ],
          );
        },
      ),
    );
  }
}
