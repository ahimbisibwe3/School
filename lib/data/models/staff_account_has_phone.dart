part of 'staff_account.dart';

extension StaffAccountHasPhone on StaffAccount {
  /// False until a phone number is on the record.
  bool get hasPhone => phone.trim().isNotEmpty;

  bool get isLeadingDirector => role == UserRole.director && leading;

  /// What to call this person's position in the UI.
  String get positionLabel {
    if (isLeadingDirector) return 'Leading Director';
    final custom = position?.trim();
    if (role == UserRole.staffMember && custom != null && custom.isNotEmpty) {
      return custom;
    }
    return role.label;
  }
}
