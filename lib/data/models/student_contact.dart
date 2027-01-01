/// Phone and email of a student and the parent, shared by the Registrar and
/// the Bursar. Stored in `student_contacts`, keyed like `student_bio`.
class StudentContact {
  final String phone;
  final String email;
  final String guardianPhone;
  final String guardianName;

  const StudentContact({
    this.phone = '',
    this.email = '',
    this.guardianPhone = '',
    this.guardianName = '',
  });

  static const StudentContact empty = StudentContact();

  bool get isEmpty => phone.isEmpty && email.isEmpty && guardianPhone.isEmpty && guardianName.isEmpty;

  StudentContact trimmed() => StudentContact(
        phone: phone.trim(),
        email: email.trim(),
        guardianPhone: guardianPhone.trim(),
        guardianName: guardianName.trim(),
      );

  /// Missing fields are blank.
  factory StudentContact.fromMap(Map<String, dynamic>? data) {
    String text(String key) => data?[key] is String ? data![key] as String : '';
    return StudentContact(
      phone: text('phone'),
      email: text('email'),
      guardianPhone: text('guardianPhone'),
      guardianName: text('guardianName'),
    );
  }

  Map<String, String> toMap() => {
        'phone': phone,
        'email': email,
        'guardianPhone': guardianPhone,
        'guardianName': guardianName,
      };

  /// One line per field that differs from [before], e.g. `Phone: 0772 → 0701`.
  List<String> changesFrom(StudentContact before) {
    String show(String v) => v.isEmpty ? 'none' : v;
    final lines = <String>[];
    void check(String label, String was, String now) {
      if (was != now) lines.add('$label: ${show(was)} → ${show(now)}');
    }

    check('Phone', before.phone, phone);
    check('Email', before.email, email);
    check('Parent phone', before.guardianPhone, guardianPhone);
    check('Parent name', before.guardianName, guardianName);
    return lines;
  }

  @override
  bool operator ==(Object other) =>
      other is StudentContact &&
      other.phone == phone &&
      other.email == email &&
      other.guardianPhone == guardianPhone &&
      other.guardianName == guardianName;

  @override
  int get hashCode => Object.hash(phone, email, guardianPhone, guardianName);
}
