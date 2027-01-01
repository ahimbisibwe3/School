import 'package:material_ui/material_ui.dart';
import '../../../widgets/common/app_icon.dart';
import 'package:provider/provider.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/utils/class_catalogue.dart';
import '../../../data/models/student_record.dart';
import '../../../data/models/student_status.dart';
import '../../../data/models/subject.dart';
import '../../../data/models/tutor_account.dart';
import '../../../data/models/tutor_assignment.dart';
import '../../../data/repositories/structure_repository.dart';
import '../../../data/repositories/tutor_repository.dart';
import '../../../providers/enrolled_students_provider.dart';
import '../../../widgets/common/app_empty_state.dart';
import '../../../widgets/common/app_error_display.dart';
import '../../../widgets/common/app_loading_indicator.dart';
import '../../../widgets/staff/section_drawers.dart';
import '../../../widgets/staff/staff_drawer.dart';
import 'class_screen.dart';

part 'classes_screen_status_chip.dart';
part 'classes_screen_body.dart';

/// The Registrar's overview of every class: found from the sets and students,
/// sorted three ways, searchable, each with whether its tutors are in order.
class ClassesScreen extends StatefulWidget {
  const ClassesScreen({super.key});

  @override
  State<ClassesScreen> createState() => _ClassesScreenState();
}

class _ClassesScreenState extends State<ClassesScreen> {
  late final _students = context.read<EnrolledStudentsProvider>().watch();
  late final _subjects = StructureRepository().watchAllSubjects();
  late final _assignments =
      TutorRepository().watchAllAssignments().asBroadcastStream();
  late final _tutors = TutorRepository().watchAllTutors().asBroadcastStream();

  ClassSort _sort = ClassSort.byDefault;
  String _query = '';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: const DrawerMenuButton(),
        title: const Text('Academic Structure'),
      ),
      drawer: academicDrawer(context, current: 'structure'),
      body: StreamBuilder<List<StudentRecord>>(
        stream: _students,
        builder: (context, studentSnap) => StreamBuilder<List<Subject>>(
          stream: _subjects,
          builder: (context, subjectSnap) =>
              StreamBuilder<List<TutorAssignment>>(
            stream: _assignments,
            builder: (context, assignmentSnap) =>
                StreamBuilder<List<TutorAccount>>(
              stream: _tutors,
              builder: (context, tutorSnap) {
                final error = studentSnap.error ??
                    subjectSnap.error ??
                    assignmentSnap.error ??
                    tutorSnap.error;
                if (error != null) {
                  return AppErrorDisplay(
                    failure: UnknownFailure(error.toString()),
                  );
                }
                final students = studentSnap.data;
                final subjects = subjectSnap.data;
                final assignments = assignmentSnap.data;
                final tutors = tutorSnap.data;
                if (students == null ||
                    subjects == null ||
                    assignments == null ||
                    tutors == null) {
                  return const AppLoadingIndicator();
                }
                return _body(students, subjects, assignments, tutors);
              },
            ),
          ),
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

