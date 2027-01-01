import '../../core/constants/staff_roles.dart';
import '../../core/constants/user_role.dart';
import 'staff_account.dart';

/// The tabs of the Principal's staff screen. Everyone sits in exactly one.
enum StaffGroup {
  directors('Directors'),
  principal('Principal'),
  tutors('Tutors'),
  registrar('Registrar and assistants'),
  bursar('Bursar and assistants'),
  other('Other staff');

  final String label;
  const StaffGroup(this.label);

  /// Where [staff] belongs. A person holding two duties sits in the first
  /// that fits: the Registrar and Bursar sides before Tutors. The Deputy sits
  /// with the Principal, as both are Principal level.
  static StaffGroup of(StaffAccount staff) {
    switch (staff.role) {
      case UserRole.director:
        return StaffGroup.directors;
      case UserRole.principal:
      case UserRole.deputyPrincipal:
        return StaffGroup.principal;
      case UserRole.registrar:
        return StaffGroup.registrar;
      case UserRole.bursar:
        return StaffGroup.bursar;
      default:
        if (staff.hasRole(StaffRole.registrarAssistant)) {
          return StaffGroup.registrar;
        }
        if (staff.hasRole(StaffRole.bursarAssistant)) return StaffGroup.bursar;
        if (staff.hasRole(StaffRole.tutor)) return StaffGroup.tutors;
        return StaffGroup.other;
    }
  }

  /// [staff] split into every group, in tab order; each group keeps the order
  /// it was given in. A group nobody is in is an empty list.
  static Map<StaffGroup, List<StaffAccount>> split(
    Iterable<StaffAccount> staff,
  ) {
    final groups = {for (final g in StaffGroup.values) g: <StaffAccount>[]};
    for (final s in staff) {
      groups[of(s)]!.add(s);
    }
    return groups;
  }
}
