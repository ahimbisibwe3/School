import 'dart:convert';

/// What the phone keeps, in its protected storage, to sign in by fingerprint
/// or face: the account's own email and password, and the door it uses.
class SavedLogin {
  final String email;
  final String password;

  /// 'staff' or 'student': the sign-in screen the account belongs to.
  final String door;

  const SavedLogin({
    required this.email,
    required this.password,
    required this.door,
  });

  String toJson() =>
      jsonEncode({'email': email, 'password': password, 'door': door});

  /// Null for anything that is not a complete saved login.
  static SavedLogin? fromJson(String? text) {
    if (text == null) return null;
    try {
      final data = jsonDecode(text);
      if (data is! Map) return null;
      final email = data['email'];
      final password = data['password'];
      final door = data['door'];
      if (email is! String || password is! String || door is! String) {
        return null;
      }
      if (email.isEmpty || password.isEmpty) return null;
      return SavedLogin(email: email, password: password, door: door);
    } on FormatException {
      return null;
    }
  }
}
