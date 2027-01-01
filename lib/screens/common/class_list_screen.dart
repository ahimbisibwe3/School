import 'package:material_ui/material_ui.dart';
import '../../widgets/common/app_icon.dart';
import 'package:provider/provider.dart';

import '../../core/errors/app_failure.dart';
import '../../core/utils/class_catalogue.dart';
import '../../data/models/student_record.dart';
import '../../data/models/student_status.dart';
import '../../data/models/subject.dart';
import '../../data/repositories/structure_repository.dart';
import '../../providers/enrolled_students_provider.dart';
import '../../widgets/common/app_empty_state.dart';
import '../../widgets/common/app_error_display.dart';
import '../../widgets/common/app_loading_indicator.dart';

part 'class_list_screen_widgets.dart';
part 'class_list_screen_body.dart';

class _ClassListScreenState extends State<ClassListScreen> {
  late final _students = context.read<EnrolledStudentsProvider>().watch();
  late final _subjects = StructureRepository().watchAllSubjects();
  String _query = '';
  ClassSort _sort = ClassSort.byDefault;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.title), actions: widget.actions),
      drawer: widget.drawer,
      body: StreamBuilder<List<StudentRecord>>(
        stream: _students,
        builder: (context, studentSnap) => StreamBuilder<List<Subject>>(
          stream: _subjects,
          builder: (context, subjectSnap) {
            final error = studentSnap.error ?? subjectSnap.error;
            if (error != null) {
              return AppErrorDisplay(failure: UnknownFailure(error.toString()));
            }
            final students = studentSnap.data;
            final subjects = subjectSnap.data;
            if (students == null || subjects == null) {
              return const AppLoadingIndicator();
            }
            return _body(students, subjects);
          },
        ),
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  final String text;
  const _Heading(this.text);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
        child: Text(text, style: Theme.of(context).textTheme.titleSmall),
      );
}

/// Green with the number of units; amber when the class has none yet.
class _UnitsChip extends StatelessWidget {
  final int units;
  const _UnitsChip(this.units);

  @override
  Widget build(BuildContext context) {
    final color = units > 0 ? Colors.green : Colors.amber;
    return Chip(
      visualDensity: VisualDensity.compact,
      backgroundColor: color.withValues(alpha: 0.2),
      side: BorderSide(color: color),
      label: Text(units == 0 ? 'No units' : '$units unit${units == 1 ? '' : 's'}'),
    );
  }
}

/// Opens the class list so that tapping a class returns it, for a screen that
/// filters by class. Null when the person goes back without choosing.
Future<ClassGroup?> pickClass(
  BuildContext context, {
  String title = 'Choose a class',
}) =>
    Navigator.of(context).push<ClassGroup>(
      MaterialPageRoute<ClassGroup>(
        builder: (_) => ClassListScreen(
          title: title,
          onOpen: (context, group) => Navigator.of(context).pop(group),
        ),
      ),
    );
