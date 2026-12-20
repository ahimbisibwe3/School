import 'package:flutter_test/flutter_test.dart';
import 'package:configsch_mobile_app/core/router/app_routes.dart';
import 'package:configsch_mobile_app/core/router/route_access.dart';

void main() {
  test('a Registrar assistant may open admission applications', () {
    expect(registrarAssistantMay(AppRoutes.registrarAdmissions), isTrue);
  });

  group('screens a Registrar assistant may open', () {
    test('students, intakes, re-entry, the number format and tutors', () {
      for (final path in [
        AppRoutes.registrarStudents,
        AppRoutes.registrarIntakes,
        AppRoutes.registrarReentry,
        AppRoutes.registrarReentryStudent,
        AppRoutes.registrarStudentNumber,
        AppRoutes.registrarTutors,
        AppRoutes.registrarDepartedTutors,
      ]) {
        expect(registrarAssistantMay(path), isTrue, reason: path);
      }
    });

    test('result slips, transcripts and the signed documents list', () {
      for (final path in [
        AppRoutes.registrarDocuments,
        AppRoutes.signedDocuments,
        AppRoutes.signedDocument,
      ]) {
        expect(registrarAssistantMay(path), isTrue, reason: path);
      }
    });

    test('the student bio data and the discipline inbox', () {
      for (final path in [
        AppRoutes.registrarStudentBio,
        AppRoutes.disciplineInbox,
      ]) {
        expect(registrarAssistantMay(path), isTrue, reason: path);
      }
    });

    test('the academic screens', () {
      for (final path in [
        AppRoutes.registrarStructure,
        AppRoutes.registrarTimetables,
        AppRoutes.registrarSemesterCalendar,
        AppRoutes.registrarPublishResults,
      ]) {
        expect(registrarAssistantMay(path), isTrue, reason: path);
      }
    });

    test('still not the Registrar\'s own screens', () {
      for (final path in [
        AppRoutes.registrarTrash,
      ]) {
        expect(registrarAssistantMay(path), isFalse, reason: path);
      }
    });
  });
}
