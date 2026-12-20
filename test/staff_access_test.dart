import 'package:flutter_test/flutter_test.dart';
import 'package:configsch_mobile_app/core/constants/staff_roles.dart';
import 'package:configsch_mobile_app/core/constants/user_role.dart';
import 'package:configsch_mobile_app/core/router/app_routes.dart';
import 'package:configsch_mobile_app/core/utils/staff_access.dart';

void main() {
  test('only the Principal can add the Deputy, Registrar and Bursar', () {
    expect(StaffAccess(UserRole.principal).canAddStaff, isTrue);
    for (final role in [
      UserRole.deputyPrincipal,
      UserRole.registrar,
      UserRole.bursar,
      UserRole.staffMember,
      UserRole.director,
    ]) {
      expect(StaffAccess(role).canAddStaff, isFalse, reason: '$role');
    }
  });

  group('who can reach what from the side drawers', () {
    test('Principal and Deputy view the academic areas but do not edit them', () {
      for (final role in [UserRole.principal, UserRole.deputyPrincipal]) {
        final a = StaffAccess(role);
        expect(a.canManageStaff, isTrue, reason: '$role');
        expect(a.canSeeTutors, isTrue);
        expect(a.canSeeStudents, isTrue);
        expect(a.canSeeAcademic, isTrue);
        expect(a.canSeeFees, isTrue);
        expect(a.canEditStructure, isFalse);
        expect(a.canRegisterStudents, isFalse);
        expect(a.canSetStudentNumberFormat, isFalse);
        expect(a.canEnterCoursework, isFalse);
        expect(a.canRecordAttendance, isFalse);
        expect(a.canManageResultAccess, isFalse);
      }
    });

    test('Registrar edits the academic side but has no staff or fee access', () {
      final a = StaffAccess(UserRole.registrar);
      expect(a.canManageStaff, isFalse);
      expect(a.canSeeTutors, isTrue);
      expect(a.canSeeStudents, isTrue);
      expect(a.canSeeAcademic, isTrue);
      expect(a.canSeeFees, isFalse);
      expect(a.canEditStructure, isTrue);
      expect(a.canRegisterStudents, isTrue);
      expect(a.canSetStudentNumberFormat, isTrue);
      expect(a.canEnterCoursework, isTrue);
      expect(a.canRecordAttendance, isTrue);
      expect(a.canManageResultAccess, isFalse);
    });

    test('Bursar reaches students (their fees) and nothing academic', () {
      final a = StaffAccess(UserRole.bursar);
      expect(a.canSeeStudents, isTrue);
      expect(a.canSeeFees, isTrue);
      expect(a.isBursar, isTrue);
      expect(a.canManageStaff, isFalse);
      expect(a.canSeeTutors, isFalse);
      expect(a.canSeeAcademic, isFalse);
      expect(a.canEditStructure, isFalse);
      expect(a.canRegisterStudents, isFalse);
      expect(a.canEnterCoursework, isFalse);
      expect(a.canRecordAttendance, isFalse);
      expect(a.canManageResultAccess, isTrue);
    });

    test('a Registrar assistant admits, re-enters and sets intakes; deleting the format stays with the Registrar', () {
      final assistant = StaffAccess(
        UserRole.staffMember,
        roles: [StaffRole.registrarAssistant],
      );
      expect(assistant.canRegisterStudents, isTrue);
      expect(assistant.canSetStudentNumberFormat, isTrue);
      expect(assistant.canManageIntakes, isTrue);
      expect(assistant.canReenterStudents, isTrue);
      expect(assistant.canPrepareDocuments, isTrue);
      expect(assistant.canDeleteStudentNumberFormat, isFalse);
      expect(StaffAccess(UserRole.registrar).canDeleteStudentNumberFormat, isTrue);
      // A Bursar assistant gets none of this.
      final bursarAssistant = StaffAccess(
        UserRole.staffMember,
        roles: [StaffRole.bursarAssistant],
      );
      expect(bursarAssistant.canRegisterStudents, isFalse);
      expect(bursarAssistant.canManageIntakes, isFalse);
      expect(bursarAssistant.canReenterStudents, isFalse);
      expect(bursarAssistant.canPrepareDocuments, isFalse);
    });

    test('a custom position and a signed-out user reach nothing', () {
      for (final role in [UserRole.staffMember, null]) {
        final a = StaffAccess(role);
        expect(a.canManageStaff, isFalse, reason: '$role');
        expect(a.canSeeTutors, isFalse);
        expect(a.canSeeStudents, isFalse);
        expect(a.canSeeAcademic, isFalse);
        expect(a.canSeeFees, isFalse);
        expect(a.canEditStructure, isFalse);
        expect(a.canEnterCoursework, isFalse);
        expect(a.canRecordAttendance, isFalse);
        expect(a.canManageResultAccess, isFalse);
      }
    });
  });

  group('the Home entry goes to the right home screen', () {
    test('each role has its own home', () {
      expect(StaffAccess(UserRole.principal).homeRoute,
          AppRoutes.principalDashboard);
      expect(StaffAccess(UserRole.deputyPrincipal).homeRoute,
          AppRoutes.principalDashboard);
      expect(StaffAccess(UserRole.registrar).homeRoute,
          AppRoutes.registrarDashboard);
      expect(
          StaffAccess(UserRole.bursar).homeRoute, AppRoutes.bursarDashboard);
      expect(StaffAccess(UserRole.staffMember).homeRoute, AppRoutes.staffHome);
    });

    test('someone who is not staff is sent to the role screen', () {
      expect(StaffAccess(UserRole.tutor).homeRoute, AppRoutes.roleSelect);
      expect(StaffAccess(UserRole.student).homeRoute, AppRoutes.roleSelect);
      expect(StaffAccess(null).homeRoute, AppRoutes.roleSelect);
    });
  });

  group('ownership: one person for each duty', () {
    test('the Registrar suspends tutors; terminating is the Directors\' alone', () {
      final registrar = StaffAccess(UserRole.registrar);
      expect(registrar.canSuspendTutors, isTrue);
      expect(registrar.canOpenArchive, isFalse);
    });

    test('Principal and Deputy suspend tutors, open the Archive and moderate Public Space', () {
      for (final role in [UserRole.principal, UserRole.deputyPrincipal]) {
        expect(StaffAccess(role).canSuspendTutors, isTrue, reason: '$role');
        expect(StaffAccess(role).canOpenArchive, isTrue);
        expect(StaffAccess(role).canIssueTutorCodes, isTrue);
        expect(role.canModeratePublic, isTrue);
      }
      for (final role in [UserRole.registrar, UserRole.bursar, UserRole.staffMember]) {
        expect(StaffAccess(role).canOpenArchive, isFalse, reason: '$role');
        expect(StaffAccess(role).canIssueTutorCodes, isFalse, reason: '$role');
        expect(role.canModeratePublic, isFalse);
      }
      for (final role in [UserRole.bursar, UserRole.staffMember]) {
        expect(StaffAccess(role).canSuspendTutors, isFalse, reason: '$role');
      }
    });

    test('a Registrar assistant works with tutors, but cannot approve, terminate or archive', () {
      final a = StaffAccess(UserRole.staffMember, roles: [StaffRole.registrarAssistant]);
      expect(a.canSeeTutors, isTrue);
      expect(a.canSuspendTutors, isTrue);
      expect(a.canAssignTutors, isTrue);
      expect(a.canHandOverWork, isTrue);
      expect(a.canReviewDepartedTutors, isTrue);
      expect(a.canApproveTutors, isFalse);
      expect(a.canOpenArchive, isFalse);
      expect(a.canIssueTutorCodes, isFalse);
      final b = StaffAccess(UserRole.staffMember, roles: [StaffRole.bursarAssistant]);
      expect(b.canSeeTutors, isFalse);
      expect(b.canAssignTutors, isFalse);
      expect(b.canReviewDepartedTutors, isFalse);
    });

    test('only the Registrar and Bursar suspend their own assistants', () {
      expect(StaffAccess(UserRole.registrar).canSuspendAssistants, isTrue);
      expect(StaffAccess(UserRole.bursar).canSuspendAssistants, isTrue);
      for (final role in [UserRole.principal, UserRole.deputyPrincipal, UserRole.staffMember, UserRole.tutor]) {
        expect(StaffAccess(role).canSuspendAssistants, isFalse, reason: '$role');
      }
      expect(
        StaffAccess(UserRole.staffMember, roles: [StaffRole.registrarAssistant]).canSuspendAssistants,
        isFalse,
      );
    });

    test('the Registrar side assigns tutors, sets status and edits the bio', () {
      final registrar = StaffAccess(UserRole.registrar);
      expect(registrar.canAssignTutors, isTrue);
      expect(registrar.canSetStudentStatus, isTrue);
      expect(registrar.canEditStudentBio, isTrue);
      for (final role in [UserRole.principal, UserRole.deputyPrincipal, UserRole.bursar]) {
        final a = StaffAccess(role);
        expect(a.canAssignTutors, isFalse, reason: '$role');
        expect(a.canSetStudentStatus, isFalse);
        expect(a.canEditStudentBio, isFalse);
        expect(a.canDecideDiscipline, isFalse, reason: '$role');
      }
      final assistant = StaffAccess(UserRole.staffMember, roles: [StaffRole.registrarAssistant]);
      expect(assistant.canAssignTutors, isTrue);
      expect(assistant.canSetStudentStatus, isTrue);
      expect(assistant.canEditStudentBio, isTrue);
    });

    test('an assistant verifies and ignores discipline reports', () {
      final registrar = StaffAccess(UserRole.registrar);
      expect(registrar.canDecideDiscipline, isTrue);
      expect(registrar.canIgnoreDisciplineReports, isTrue);
      final assistant = StaffAccess(UserRole.staffMember, roles: [StaffRole.registrarAssistant]);
      expect(assistant.canDecideDiscipline, isTrue);
      expect(assistant.canIgnoreDisciplineReports, isTrue);
      final other = StaffAccess(UserRole.staffMember, roles: [StaffRole.bursarAssistant]);
      expect(other.canDecideDiscipline, isFalse);
      expect(other.canIgnoreDisciplineReports, isFalse);
    });

    test('the Registrar side hands a leaver\'s work to a replacement tutor', () {
      expect(StaffAccess(UserRole.registrar).canHandOverWork, isTrue);
      for (final role in [UserRole.principal, UserRole.deputyPrincipal, UserRole.bursar]) {
        expect(StaffAccess(role).canHandOverWork, isFalse, reason: '$role');
      }
      final assistant = StaffAccess(UserRole.staffMember, roles: [StaffRole.registrarAssistant]);
      expect(assistant.canHandOverWork, isTrue);
    });

    test('student personal info is read by the Registrar side, Bursar side and Principal', () {
      for (final a in [
        StaffAccess(UserRole.registrar),
        StaffAccess(UserRole.bursar),
        StaffAccess(UserRole.principal),
        StaffAccess(UserRole.deputyPrincipal),
        StaffAccess(UserRole.staffMember, roles: [StaffRole.registrarAssistant]),
        StaffAccess(UserRole.staffMember, roles: [StaffRole.bursarAssistant]),
      ]) {
        expect(a.canSeeStudentBio, isTrue);
      }
      expect(StaffAccess(UserRole.staffMember).canSeeStudentBio, isFalse);
      expect(StaffAccess(null).canSeeStudentBio, isFalse);
    });

    test('placements are edited by the Registrar side only', () {
      expect(StaffAccess(UserRole.registrar).canEditPlacements, isTrue);
      expect(StaffAccess(UserRole.principal).canEditPlacements, isFalse);
      expect(StaffAccess(UserRole.bursar).canEditPlacements, isFalse);
    });

    test('teaching progress: Principal level, Registrar and his assistants only', () {
      for (final a in [
        StaffAccess(UserRole.principal),
        StaffAccess(UserRole.deputyPrincipal),
        StaffAccess(UserRole.registrar),
        StaffAccess(UserRole.staffMember, roles: [StaffRole.registrarAssistant]),
      ]) {
        expect(a.canSeeTeachingProgress, isTrue);
      }
      for (final a in [
        StaffAccess(UserRole.bursar),
        StaffAccess(UserRole.staffMember, roles: [StaffRole.bursarAssistant]),
        StaffAccess(UserRole.staffMember),
        StaffAccess(UserRole.tutor),
        StaffAccess(null),
      ]) {
        expect(a.canSeeTeachingProgress, isFalse);
      }
    });
  });
}
