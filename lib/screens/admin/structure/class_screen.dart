import 'package:material_ui/material_ui.dart';
import '../../../widgets/common/app_icon.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/utils/class_catalogue.dart';
import '../../../data/models/subject.dart';
import '../../../data/models/tutor_account.dart';
import '../../../data/models/tutor_assignment.dart';
import '../../../data/repositories/structure_repository.dart';
import '../../../data/repositories/tutor_repository.dart';
import '../../../widgets/common/app_error_display.dart';
import '../../../widgets/common/app_loading_indicator.dart';
import '../../../core/utils/staff_access.dart';
import 'add_subject_dialog.dart';
import 'class_standard_units.dart';
import 'class_subject_actions.dart';
import 'class_subject_tile.dart';

part 'class_screen_body.dart';
part 'class_screen_subject_tile.dart';
part 'class_screen_add_subject.dart';

/// One class: who it is, and its subjects with their topics and tutors,
/// grouped under Year and Semester headings (its own semester open first).
class ClassScreen extends StatefulWidget {
  final ClassGroup group;
  const ClassScreen({super.key, required this.group});

  @override
  State<ClassScreen> createState() => _ClassScreenState();
}

class _ClassScreenState extends State<ClassScreen> {
  late final _subjects =
      StructureRepository().watchSubjectsForTrack(widget.group.programType);
  late final _assignments =
      TutorRepository().watchAllAssignments().asBroadcastStream();
  late final _tutors = TutorRepository().watchAllTutors().asBroadcastStream();

  @override
  Widget build(BuildContext context) {
    final g = widget.group;
    return Scaffold(
      appBar: AppBar(title: Text('${g.course} · Set ${setLabel(g.setNumber)}')),
      body: StreamBuilder<List<Subject>>(
        stream: _subjects,
        builder: (context, subjectSnap) =>
            StreamBuilder<List<TutorAssignment>>(
          stream: _assignments,
          builder: (context, assignmentSnap) =>
              StreamBuilder<List<TutorAccount>>(
            stream: _tutors,
            builder: (context, tutorSnap) {
              final error =
                  subjectSnap.error ?? assignmentSnap.error ?? tutorSnap.error;
              if (error != null) {
                return AppErrorDisplay(
                  failure: UnknownFailure(error.toString()),
                );
              }
              final subjects = subjectSnap.data;
              final assignments = assignmentSnap.data;
              final tutors = tutorSnap.data;
              if (subjects == null || assignments == null || tutors == null) {
                return const AppLoadingIndicator();
              }
              return _body(subjects, assignments, tutors);
            },
          ),
        ),
      ),
    );
  }
}
