import 'package:cloud_firestore/cloud_firestore.dart';
import 'staff_account.dart';
import 'termination.dart';

/// Tutor status. A new tutor is [pending] until the Principal or Deputy
/// level approves. Tutors can terminate themselves but not suspend.
enum AccountStatus {
  pending,
  active,
  suspended,
  terminated,
}

/// Tutor account, created by self-registration.
class TutorAccount {
  final String id; // matches Firebase Auth uid
  final String name;
  final String email;

  /// Given when registering, so the Principal can call to confirm who it is.
  final String phone;
  final AccountStatus status;
  final DateTime registeredAt;

  /// Set only for a terminated record.
  final Termination? termination;

  /// The Registrar's sign-off on the audit of a departed tutor's work.
  final DateTime? auditReviewedAt;
  final String auditNote;

  const TutorAccount({
    required this.id,
    required this.name,
    required this.email,
    required this.status,
    required this.registeredAt,
    this.phone = '',
    this.termination,
    this.auditReviewedAt,
    this.auditNote = '',
  });

  bool get isActive => status == AccountStatus.active;
  // A tutor is staff and is never pending; applications wait as applications.
  bool get isPending => status == AccountStatus.pending;
  bool get isAuditReviewed => auditReviewedAt != null;

  /// A tutor is a staff member; this is that record seen as the tutor account
  /// the tutor screens work with. The staff record decides.
  factory TutorAccount.fromStaff(StaffAccount staff) {
    return TutorAccount(
      id: staff.id,
      name: staff.name,
      email: staff.email,
      phone: staff.phone,
      status: switch (staff.status) {
        StaffStatus.active => AccountStatus.active,
        StaffStatus.terminated => AccountStatus.terminated,
        _ => AccountStatus.suspended,
      },
      registeredAt: staff.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0),
      termination: staff.termination,
      auditReviewedAt: staff.auditReviewedAt,
      auditNote: staff.auditNote,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'email': email,
      if (phone.isNotEmpty) 'phone': phone,
      'status': status.name,
      'registeredAt': Timestamp.fromDate(registeredAt),
    };
  }
}
