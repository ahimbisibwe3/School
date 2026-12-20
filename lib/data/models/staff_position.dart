import 'package:cloud_firestore/cloud_firestore.dart';
import '../../core/constants/user_role.dart';
import 'staff_account.dart';

/// Staff list entry: four built-in or custom. Picking one grants nothing; it
/// checks sign-in.
class StaffPosition {
  /// Doc id, or role name if built-in.
  final String id;
  final String title;

  /// The role an account in this position has.
  final UserRole role;
  final bool isCustom;

  const StaffPosition({
    required this.id,
    required this.title,
    required this.role,
    this.isCustom = false,
  });

  /// Listed above the others; not in [defaults], which the staff list owns.
  static const StaffPosition director = StaffPosition(
    id: 'director',
    title: 'Director',
    role: UserRole.director,
  );

  static const StaffPosition principal = StaffPosition(
    id: 'principal',
    title: 'Principal',
    role: UserRole.principal,
  );

  static const StaffPosition deputyPrincipal = StaffPosition(
    id: 'deputyPrincipal',
    title: 'Deputy Principal',
    role: UserRole.deputyPrincipal,
  );

  static const StaffPosition registrar = StaffPosition(
    id: 'registrar',
    title: 'Registrar',
    role: UserRole.registrar,
  );

  static const StaffPosition bursar = StaffPosition(
    id: 'bursar',
    title: 'Bursar',
    role: UserRole.bursar,
  );

  /// The built-in positions, in the order they are listed.
  static const List<StaffPosition> defaults = [
    principal,
    deputyPrincipal,
    registrar,
    bursar,
  ];

  /// One holder each; sign-in works only for them.
  bool get isSingleHolder =>
      role == UserRole.principal || role == UserRole.deputyPrincipal;

  /// True if [account] is someone in this position.
  bool matches(StaffAccount account) {
    if (isCustom) {
      return account.role == UserRole.staffMember &&
          (account.position ?? '').trim().toLowerCase() ==
              title.trim().toLowerCase();
    }
    return account.role == role;
  }

  factory StaffPosition.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data()!;
    return StaffPosition(
      id: doc.id,
      title: data['title'] as String,
      role: UserRole.staffMember,
      isCustom: true,
    );
  }
}
