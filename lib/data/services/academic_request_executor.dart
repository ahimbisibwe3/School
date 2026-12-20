import '../../core/constants/academic_structure.dart';
import '../../core/constants/course_catalogue.dart';
import '../../core/errors/app_failure.dart';
import '../models/pending_action.dart';
import '../models/semester_calendar.dart';
import '../models/semester_end.dart';
import '../models/timetable.dart';
import '../repositories/semester_calendar_repository.dart';
import '../repositories/structure_repository.dart';
import '../repositories/timetable_repository.dart';
import '../repositories/uhpab_publish_repository.dart';

/// Carries out an assistant's approved academic requests, as the Registrar.
class AcademicRequestExecutor {
  Future<void> apply(PendingType type, Map<String, dynamic> p) async {
    String text(String key) => p[key] as String;
    int number(String key) => (p[key] as num).toInt();
    ProgramType program() => ProgramType.values.byName(text('programType'));
    Timetable timetable(String id) => Timetable.fromMap(
          id,
          Map<String, dynamic>.from(p['timetable'] as Map),
        );

    switch (type) {
      case PendingType.subjectCreate:
        await StructureRepository().createSubject(
          name: text('name'),
          programType: program(),
          year: number('year'),
          semester: number('semester'),
        );
      case PendingType.subjectUnits:
        final names = Map<String, dynamic>.from(p['units'] as Map);
        await StructureRepository().addStandardSubjects(
          programType: program(),
          year: number('year'),
          semester: number('semester'),
          units: {
            for (final unit
                in standardUnits(program(), number('year'), number('semester')))
              if (names[unit.code] != null) unit: names[unit.code] as String,
          },
        );
      case PendingType.subjectRename:
        await StructureRepository()
            .renameSubject(text('subjectId'), text('name'));
      case PendingType.subjectTopics:
        await StructureRepository().setTopics(
          text('subjectId'),
          List<String>.from(p['topics'] as List),
        );
      case PendingType.timetableCreate:
        await TimetableRepository().create(timetable(''));
      case PendingType.timetableSave:
        final current = await TimetableRepository().get(text('id'));
        if (current == null ||
            current.updatedAt?.millisecondsSinceEpoch != p['basedOn']) {
          throw const UnknownFailure(
            'The timetable changed after this request. Reject it and ask '
            'for the change again.',
          );
        }
        await TimetableRepository().save(timetable(text('id')));
      case PendingType.timetableStatus:
        await TimetableRepository().setStatus(
          text('id'),
          TimetableStatus.values.byName(text('status')),
        );
      case PendingType.semesterDate:
        final date = SemesterEnd.parse(text('date'));
        if (date == null) throw const UnknownFailure('That date is not valid.');
        await SemesterCalendarRepository()
            .setDate(CalendarDate.values.byName(text('field')), date);
      case PendingType.resultsPublish:
        final repository = UhpabPublishRepository();
        final plan = await repository.buildPlan(text('semesterKey'));
        // The Registrar approves what was proposed, not something newer.
        if (plan.headline != text('headline')) {
          throw const CourseworkFailure(
            'The marks or registrations changed after this request. Reject '
            'it and ask for the results to be checked again.',
          );
        }
        await repository.publish(
          semesterKey: text('semesterKey'),
          plan: plan,
        );
      default:
        throw const UnknownFailure('This request cannot be approved here.');
    }
  }
}
