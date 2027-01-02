import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/utils/tutor_topic_plan.dart';
import '../../../data/models/subject.dart';
import '../../../data/models/tutor_account.dart';
import '../../../data/models/tutor_assignment.dart';
import '../../../data/repositories/structure_repository.dart';
import '../../../data/repositories/tutor_repository.dart';
import '../../../widgets/staff/tutor_directory.dart';
import 'name_dialog.dart';

part 'class_subject_actions_name.dart';
part 'class_subject_actions_assign_topics.dart';
part 'class_subject_actions_pick_tutor_for_topics.dart';
part 'class_subject_actions_ask_name.dart';

/// What the Registrar does to one subject's tutors and topics. Every change
/// goes through the repository, so it meets the same approval step as before.
class SubjectActions {
  final BuildContext context;
  final Subject subject;
  final List<TutorAssignment> assignments;
  final List<TutorAccount> tutors;
  final List<Subject> allSubjects;
  final _repository = TutorRepository();
  final _structure = StructureRepository();

  SubjectActions({
    required this.context,
    required this.subject,
    required this.assignments,
    required this.tutors,
    required this.allSubjects,
  });
}
