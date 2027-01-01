part of 'tutor_assignment_list.dart';

/// A tutor's subjects, each with a Remove button. Removing moves the
/// assignment to the Trash, or sends it to the Registrar for approval while
/// his Auto-verify is off.
class TutorAssignmentList extends StatefulWidget {
  final String tutorId;
  final TutorProvider tutorProvider;

  const TutorAssignmentList({
    super.key,
    required this.tutorId,
    required this.tutorProvider,
  });

  @override
  State<TutorAssignmentList> createState() => _TutorAssignmentListState();
}
