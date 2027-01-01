import 'package:cloud_firestore/cloud_firestore.dart';
import '../../core/constants/staff_roles.dart';
import '../../core/constants/user_role.dart';
import 'termination.dart';

part 'staff_account_sorted_by_rank.dart';
part 'staff_account_has_phone.dart';
part 'staff_account_from_firestore.dart';

/// Staff account (ID = Auth uid); writes governed by rules.
enum StaffStatus { active, suspended, terminated }

class StaffAccount {
  final String id;
  final String name;
  final String email;

  /// Every staff member has one, so the Principal can reach them. Empty only
  /// until they add it (the one-time prompt).
  final String phone;
  final UserRole role;
  final StaffStatus status;
  final DateTime? createdAt;
  final String? createdBy;

  /// Custom title; staffMember only.
  final String? position;

  /// Granted roles; empty for built-ins.
  final List<StaffRole> roles;

  /// Set only for a terminated record.
  final Termination? termination;

  /// Directors only: the one Leading Director.
  final bool leading;

  /// A departed tutor's record: the Registrar's sign-off on the audit of
  /// their work.
  final DateTime? auditReviewedAt;
  final String auditNote;

  const StaffAccount({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    required this.status,
    this.phone = '',
    this.createdAt,
    this.createdBy,
    this.position,
    this.roles = const [],
    this.termination,
    this.leading = false,
    this.auditReviewedAt,
    this.auditNote = '',
  });

  bool get isActive => status == StaffStatus.active;

  /// A tutor who moved into staff: a custom-position member whose only role
  /// is Tutor. They sign in as a tutor. Someone who holds Tutor beside other
  /// roles stays a staff session so those duties keep working.
  bool get isTutorOnly =>
      role == UserRole.staffMember &&
      roles.length == 1 &&
      roles.first == StaffRole.tutor;

  /// Custom-position member holding [role]; never built-ins.
  bool hasRole(StaffRole role) =>
      this.role == UserRole.staffMember && roles.contains(role);

  factory StaffAccount.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) =>
      _staffAccountFromFirestore(doc);
}
