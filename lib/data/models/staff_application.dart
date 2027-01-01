import 'package:cloud_firestore/cloud_firestore.dart';

/// A request to join the staff, made by the person themselves. They have no
/// `staff` record until a Principal or Deputy approves them.
class StaffApplication {
  final String id; // matches Firebase Auth uid
  final String name;
  final String email;
  final String phone;
  final String position;
  final String description;

  /// True when the person typed their own position (Other).
  final bool isOther;

  /// 'pending' (waiting) or 'rejected'.
  final String status;

  /// The email address has been confirmed through the link sent to it.
  final bool verified;
  final String? rejectionReason;
  final DateTime? createdAt;

  const StaffApplication({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.position,
    this.description = '',
    this.isOther = false,
    this.status = 'pending',
    this.verified = false,
    this.rejectionReason,
    this.createdAt,
  });

  bool get isPending => status == 'pending';
  bool get isRejected => status == 'rejected';

  /// Titles nobody may apply for. The rules check the same list.
  static const List<String> seniorTitles = [
    'director',
    'principal',
    'deputy principal',
    'registrar',
    'bursar',
  ];

  static bool isSeniorTitle(String title) =>
      seniorTitles.contains(title.trim().toLowerCase());

  /// The fields written when applying. The rules allow exactly these.
  static Map<String, dynamic> toNewRecord({
    required String name,
    required String email,
    required String phone,
    required String position,
    required String description,
    required bool isOther,
  }) =>
      {
        'name': name.trim(),
        'email': email.trim(),
        'phone': phone.trim(),
        'position': position.trim(),
        'description': description.trim(),
        'isOther': isOther,
        'status': 'pending',
        'verified': false,
        'createdAt': FieldValue.serverTimestamp(),
      };

  factory StaffApplication.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data()!;
    final created = data['createdAt'];
    return StaffApplication(
      id: doc.id,
      name: data['name'] as String? ?? '',
      email: data['email'] as String? ?? '',
      phone: data['phone'] as String? ?? '',
      position: data['position'] as String? ?? '',
      description: data['description'] as String? ?? '',
      isOther: data['isOther'] as bool? ?? false,
      status: data['status'] as String? ?? 'pending',
      verified: data['verified'] as bool? ?? false,
      rejectionReason: data['rejectionReason'] as String?,
      createdAt: created is Timestamp ? created.toDate() : null,
    );
  }
}
