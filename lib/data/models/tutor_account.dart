import 'package:cloud_firestore/cloud_firestore.dart';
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
  bool get isPending => status == AccountStatus.pending;
  bool get isAuditReviewed => auditReviewedAt != null;

  factory TutorAccount.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data()!;
    return TutorAccount(
      termination: Termination.fromRecord(data),
      auditReviewedAt: (data['auditReviewedAt'] as Timestamp?)?.toDate(),
      auditNote: data['auditNote'] as String? ?? '',
      id: doc.id,
      name: data['name'] as String,
      email: data['email'] as String,
      phone: data['phone'] as String? ?? '',
      status: AccountStatus.values.byName(
        data['status'] as String? ?? 'active',
      ),
      registeredAt: (data['registeredAt'] as Timestamp).toDate(),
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
