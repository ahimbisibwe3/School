import 'dart:typed_data';

part 'school_bio_codes.dart';

/// `school/bio`: public.
class SchoolBio {
  final String name;
  final String motto;
  final String address;
  final String phone;
  final String email;
  final int? yearFounded;
  final Map<String, SchoolCode> codes;
  final Uint8List? logo;

  const SchoolBio({
    this.name = '',
    this.motto = '',
    this.address = '',
    this.phone = '',
    this.email = '',
    this.yearFounded,
    this.codes = const {},
    this.logo,
  });

  SchoolCode code(String key) => codes[key] ?? const SchoolCode();

  /// The welcome screen shows its mark only for a verified UHPAB code.
  bool get isUhpabAccredited {
    final uhpab = code('uhpab');
    return uhpab.verified && uhpab.value.trim().isNotEmpty;
  }

  /// The result PDFs' accreditation line: verified codes only.
  String get accreditationLine => [
        for (final entry in schoolCodeLabels.entries)
          if (code(entry.key).verified && code(entry.key).value.isNotEmpty)
            '${entry.value}: ${code(entry.key).value}.',
      ].join(' ');

  /// [logo] is stored separately by the repository (it needs a Blob).
  factory SchoolBio.fromMap(Map<String, dynamic> data, {Uint8List? logo}) {
    final raw = data['codes'] as Map? ?? const {};
    return SchoolBio(
      name: data['name'] as String? ?? '',
      motto: data['motto'] as String? ?? '',
      address: data['address'] as String? ?? '',
      phone: data['phone'] as String? ?? '',
      email: data['email'] as String? ?? '',
      yearFounded: data['yearFounded'] as int?,
      codes: {
        for (final key in schoolCodeLabels.keys)
          if (raw[key] is Map)
            key: SchoolCode(
              value: (raw[key] as Map)['value'] as String? ?? '',
              verified: (raw[key] as Map)['verified'] == true,
            ),
      },
      logo: logo,
    );
  }

  /// All three codes are written; a blank one is never verified.
  Map<String, dynamic> toMap() => {
        'name': name.trim(),
        'motto': motto.trim(),
        'address': address.trim(),
        'phone': phone.trim(),
        'email': email.trim(),
        'yearFounded': yearFounded,
        'codes': {
          for (final entry in schoolCodeLabels.entries)
            entry.key: {
              'label': entry.value,
              'value': code(entry.key).value.trim(),
              'verified': code(entry.key).verified &&
                  code(entry.key).value.trim().isNotEmpty,
            },
        },
      };
}

/// `director_profiles/{uid}`: read by Directors only.
class DirectorProfile {
  final String phone;
  final String address;
  final Uint8List? photo;

  /// True only when the Director chose Remove.
  final bool removePhoto;

  const DirectorProfile({
    this.phone = '',
    this.address = '',
    this.photo,
    this.removePhoto = false,
  });
}
