import 'package:shared_preferences/shared_preferences.dart';

import '../repositories/registration_repository.dart';
import 'device_access_api.dart';

part 'entry_access_entry_access.dart';

/// What the entry screen offers. "Continue without login" (Public) is always
/// there, so it is not listed here.
class EntryOptions {
  final bool showStaff;
  final bool showStudent;

  /// A small "Staff access" link for a phone the school does not know, once
  /// registration is closed.
  final bool showStaffAccessLink;

  const EntryOptions({
    required this.showStaff,
    required this.showStudent,
    required this.showStaffAccessLink,
  });

  /// When the app cannot check (no internet, first launch).
  static const unchecked = EntryOptions(
    showStaff: false,
    showStudent: true,
    showStaffAccessLink: true,
  );

  /// DEVICE_ACCESS_PLAN.md, "Behaviour":
  ///
  /// | Device                      | Open                  | Closed                     |
  /// | Recognised staff or tutor   | Staff, Student        | Staff                      |
  /// | Any other device            | Staff, Student        | Student, "Staff access"    |
  factory EntryOptions.decide({required bool open, required bool recognised}) {
    if (recognised) {
      return EntryOptions(
        showStaff: true,
        showStudent: open,
        showStaffAccessLink: false,
      );
    }
    return EntryOptions(
      showStaff: open,
      showStudent: true,
      showStaffAccessLink: !open,
    );
  }

  /// Three characters, one per option, for [SharedPreferences].
  String encode() =>
      '${showStaff ? 1 : 0}${showStudent ? 1 : 0}${showStaffAccessLink ? 1 : 0}';

  static EntryOptions? decode(String? text) {
    if (text == null || !RegExp(r'^[01]{3}$').hasMatch(text)) return null;
    return EntryOptions(
      showStaff: text[0] == '1',
      showStudent: text[1] == '1',
      showStaffAccessLink: text[2] == '1',
    );
  }
}

