import '../../core/constants/user_role.dart';
import 'staff_account.dart';
import 'tutor_account.dart';

/// The figures of a staff report. Plain counts only: no names, no emails and
/// no termination reasons leave the Principal's records.
class StaffFigures {
  StaffFigures._();

  /// Counted as the records stand now. Directors are not day-to-day staff, so
  /// they are left out; the Principal and Deputy are counted with the rest.
  static Map<String, int> figures({
    required List<StaffAccount> staff,
    required List<TutorAccount> tutors,
  }) {
    final working = staff.where((s) => s.role != UserRole.director).toList();
    int withStatus(StaffStatus status) =>
        working.where((s) => s.status == status).length;
    int active(UserRole role) => working
        .where((s) => s.role == role && s.status == StaffStatus.active)
        .length;
    int tutorsWith(AccountStatus status) =>
        tutors.where((t) => t.status == status).length;

    return {
      'Staff active (now)': withStatus(StaffStatus.active),
      'Staff suspended (now)': withStatus(StaffStatus.suspended),
      'Staff terminated (now)': withStatus(StaffStatus.terminated),
      'Registrars active (now)': active(UserRole.registrar),
      'Bursars active (now)': active(UserRole.bursar),
      'Other staff active (now)': active(UserRole.staffMember),
      'Tutors active (now)': tutorsWith(AccountStatus.active),
      'Tutors suspended (now)': tutorsWith(AccountStatus.suspended),
      'Tutors terminated (now)': tutorsWith(AccountStatus.terminated),
    };
  }
}
