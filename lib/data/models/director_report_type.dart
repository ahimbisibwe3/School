part of 'director_report.dart';

/// The kinds of report the Principal can release to Directors.
enum DirectorReportType {
  academic('Academic'),
  financial('Financial'),
  discipline('Discipline'),
  lifecycle('Student lifecycle'),
  staff('Staff');

  final String label;
  const DirectorReportType(this.label);

  /// The built-in type for an id key, or null for one the Principal made up.
  static DirectorReportType? known(String key) => values.asNameMap()[key];

  /// The id part for a typed report name: the built-in type when the name is
  /// its label or key, else the name's letters and digits joined by dashes
  /// (2 to 30 characters). Null when nothing usable is left.
  static String? keyFor(String name) {
    final t = name.trim().toLowerCase();
    for (final v in values) {
      if (v.label.toLowerCase() == t || v.name == t) return v.name;
    }
    var slug = t
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    if (slug.length > 30) slug = slug.substring(0, 30).replaceAll(RegExp(r'-+$'), '');
    return slug.length >= 2 ? slug : null;
  }
}

/// Who stands behind a released report: the preparer's typed stamp, and the
/// Principal's verification mark when he approved the Deputy's release.
class ReportStamp {
  final String uid;
  final String name;
  final String role;
  final String initials;

  const ReportStamp({
    required this.uid,
    required this.name,
    required this.role,
    required this.initials,
  });

  /// A stamp for a staff member, with initials from their typed name.
  factory ReportStamp.of({
    required String uid,
    required String name,
    required String role,
  }) =>
      ReportStamp(uid: uid, name: name, role: role, initials: initialsOf(name));

  static ReportStamp? fromMap(Object? raw) {
    if (raw is! Map) return null;
    return ReportStamp(
      uid: raw['uid'] as String? ?? '',
      name: raw['name'] as String? ?? '',
      role: raw['role'] as String? ?? '',
      initials: raw['initials'] as String? ?? '',
    );
  }

  /// `{type: typed}` for a preparer, `{mark: verified}` for the Principal.
  Map<String, dynamic> toWrite(Map<String, String> extra) => {
        'uid': uid,
        'name': name,
        'role': role,
        'initials': initials,
        ...extra,
      };

  String get roleLabel => switch (role) {
        'principal' => 'Principal',
        'deputyPrincipal' => 'Deputy Principal',
        _ => role,
      };

  /// `Grace Akello (GA), Deputy Principal`.
  String line() => '$name ($initials), $roleLabel';
}
