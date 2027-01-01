part of 'pending_action_executor.dart';

extension PendingActionExecutorClassroom on PendingActionExecutor {
  Future<void>? _applyClassroom(
    PendingType type,
    Map<String, dynamic> p,
  ) {
    String text(String key) => p[key] as String;
    List<CourseworkEntry> entries() => [
          for (final e in p['entries'] as List)
            CourseworkEntry.fromMap(Map<String, dynamic>.from(e as Map)),
        ];

    switch (type) {
      case PendingType.attendanceSave:
        final subjectId = text('subjectId');
        return AttendanceRepository().save(subjectId, {
          for (final s in p['students'] as List)
            (s as Map)['admissionNumber'] as String: s['attendance'] == null
                ? null
                : Attendance.fromMap(subjectId, s['attendance'] as Map),
        });
      case PendingType.courseworkDrafts:
        return CourseworkRepository().saveDrafts(entries());
      case PendingType.courseworkPublish:
        final ready = entries();
        if (!ready.every((e) => e.marks.isComplete)) {
          throw const UnknownFailure('Some of these marks are incomplete.');
        }
        return CourseworkRepository().publish(ready);
      case PendingType.courseworkRecall:
        return CourseworkRepository().recall(entries());
      case PendingType.disciplineSave:
        return DisciplineRepository()
            .save(DisciplineCase.fromMap(text('id'), text('admissionNumber'), p));
      case PendingType.placementSave:
        return PlacementRepository().save(
          text('admissionNumber'),
          Placement.fromMap(text('id'), p['placement'] as Map),
        );
      case PendingType.placementDelete:
        return PlacementRepository().delete(text('admissionNumber'), text('id'));
      default:
        return null;
    }
  }
}
