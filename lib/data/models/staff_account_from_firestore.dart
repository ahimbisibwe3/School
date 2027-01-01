part of 'staff_account.dart';

StaffAccount _staffAccountFromFirestore(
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
    auditReviewedAt: (data['auditReviewedAt'] as Timestamp?)?.toDate(),
    auditNote: data['auditNote'] as String? ?? '',
    position: data['position'] as String?,
    roles: [
      for (final id in (data['roles'] as List?) ?? const [])
        if (id is String && StaffRole.fromId(id) != null) StaffRole.fromId(id)!,
    ],
  );
}
