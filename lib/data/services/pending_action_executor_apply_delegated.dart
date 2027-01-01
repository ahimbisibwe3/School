part of 'pending_action_executor.dart';

extension PendingActionExecutorDelegated on PendingActionExecutor {
  Future<void>? _applyDelegated(
    PendingType type,
    Map<String, dynamic> p,
  ) {
    String text(String key) => p[key] as String;

    switch (type) {
      case PendingType.studentStatus:
      case PendingType.studentBio:
      case PendingType.disciplineVerify:
      case PendingType.disciplineIgnore:
        return StudentRequestExecutor().apply(type, p);
      case PendingType.subjectDelete:
        return TrashRepository()
            .moveToTrash(kind: TrashKind.subject, id: text('id'));
      case PendingType.timetableDelete:
        return TrashRepository()
            .moveToTrash(kind: TrashKind.timetable, id: text('id'));
      case PendingType.assignmentRemove:
        return TrashRepository()
            .moveToTrash(kind: TrashKind.tutorAssignment, id: text('id'));
      case PendingType.subjectCreate:
      case PendingType.subjectUnits:
      case PendingType.subjectRename:
      case PendingType.subjectTopics:
      case PendingType.timetableCreate:
      case PendingType.timetableSave:
      case PendingType.timetableStatus:
      case PendingType.semesterDate:
      case PendingType.resultsPublish:
        return AcademicRequestExecutor().apply(type, p);
      default:
        return null;
    }
  }
}
