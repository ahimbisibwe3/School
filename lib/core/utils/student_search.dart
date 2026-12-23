import '../../data/models/student_entry.dart';
import '../constants/academic_structure.dart';

/// One search box for every credential of a student. Each word typed must
/// match somewhere (name, admission number, payment code, parent names, phone
/// numbers, email, course, set, year or semester, status), in any order.
class StudentSearch {
  StudentSearch._();

  static String _plain(String s) => s.toLowerCase().trim();

  /// Letters and digits only, so `adm-jan27 001` finds `ADM/JAN27/001`.
  static String _compact(String s) =>
      s.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');

  static List<String> _words(String query) => _plain(query)
      .split(RegExp(r'\s+'))
      .where((w) => w.isNotEmpty)
      .toList();

  /// True when [query] is blank or every word of it matches [entry].
  static bool matches(StudentEntry entry, String query) {
    final words = _words(query);
    if (words.isEmpty) return true;
    final texts = _texts(entry);
    final compacts = [for (final t in texts) _compact(t)];
    for (final word in words) {
      final compactWord = _compact(word);
      final hit = texts.any((t) => t.contains(word)) ||
          (compactWord.isNotEmpty &&
              compacts.any((c) => c.contains(compactWord)));
      if (!hit) return false;
    }
    return true;
  }

  static List<StudentEntry> filter(List<StudentEntry> all, String query) =>
      _words(query).isEmpty
          ? all
          : [for (final e in all) if (matches(e, query)) e];

  /// Everything a person might type to find this student, lower case.
  static List<String> _texts(StudentEntry e) {
    final type = e.programType;
    return [
      _plain(e.name),
      _plain(e.admissionNumber),
      _plain(e.paymentNumber),
      _plain(e.contact.phone),
      _plain(e.contact.email),
      _plain(e.contact.guardianPhone),
      if (type != null) _plain(kTrackDefinitions[type]!.label),
      if (e.series != null) _plain(e.series!.label),
      if (e.setNumber != null) 'set ${e.setNumber}',
      if (e.year != null) 'year ${e.year} y${e.year}',
      if (e.semester != null) 'semester ${e.semester} sem ${e.semester} s${e.semester}',
      if (e.status != null) _plain(e.status!.label),
      if (e.currentFeeStatus != null) _plain(e.currentFeeStatus!.label),
    ];
  }
}
