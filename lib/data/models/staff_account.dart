import 'package:cloud_firestore/cloud_firestore.dart';
import '../../core/constants/staff_roles.dart';
import '../../core/constants/user_role.dart';
import 'termination.dart';

part 'staff_account_sorted_by_rank.dart';
part 'staff_account_has_phone.dart';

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
  });

  bool get isActive => status == StaffStatus.active;

  /// Custom-position member holding [role]; never built-ins.
  bool hasRole(StaffRole role) =>
      this.role == UserRole.staffMember && roles.contains(role);

  factory StaffAccount.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data()!;

    final roleName = data['role'] as String;
    final role = UserRole.values.firstWhere(
      (r) => r.name == roleName && r.isStaff,
      orElse: () => throw FormatException('Unknown staff role "$roleName"'),
    );

    // Fail closed: unknown status = suspended.
    final status = switch (data['status']) {
      'active' => StaffStatus.active,
      'terminated' => StaffStatus.terminated,
      _ => StaffStatus.suspended,
    };

    return StaffAccount(
      id: doc.id,
      name: data['name'] as String,
      email: data['email'] as String,
      phone: data['phone'] as String? ?? '',
      role: role,
      status: status,
      termination: Termination.fromRecord(data),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      createdBy: data['createdBy'] as String?,
      leading: data['leading'] == true,
      position: data['position'] as String?,
      roles: [
        for (final id in (data['roles'] as List?) ?? const [])
          if (id is String && StaffRole.fromId(id) != null) StaffRole.fromId(id)!,
      ],
    );
  }
}
