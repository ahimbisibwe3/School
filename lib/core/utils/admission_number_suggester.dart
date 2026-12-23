import '../constants/academic_structure.dart';
import 'admission_number.dart';

/// Suggests the next admission number for an intake and track. A number looks
/// like `ADM-JULY26-DNE-024`: a prefix, then a running number. Nothing about
/// the prefix is fixed: the Registrar can type any prefix, and the suggestion
/// is the highest running number under it plus one. The Registrar can always
/// overwrite the suggestion.
class AdmissionNumberSuggester {
  AdmissionNumberSuggester._();

  /// Usual short codes for the tracks; only a starting point for the prefix.
  static const Map<ProgramType, String> trackCodes = {
    ProgramType.certificateNursing: 'CN',
    ProgramType.certificateMidwifery: 'CM',
    ProgramType.diplomaDirectNursing: 'DND',
    ProgramType.diplomaDirectMidwifery: 'DMD',
    ProgramType.diplomaExtensionNursing: 'DNE',
    ProgramType.diplomaExtensionMidwifery: 'DME',
  };

  /// The usual leading part of a number.
  static const String defaultLead = 'ADM';

  /// `ADM-JULY26-DNE-` for the usual lead, intake `JULY26` and a diploma
  /// extension nursing student.
  static String prefixFor({
    required String intake,
    required ProgramType track,
    String lead = defaultLead,
  }) {
    final parts = [lead, intake, trackCodes[track] ?? '']
        .map((p) => p.trim().toUpperCase())
        .where((p) => p.isNotEmpty);
    return '${parts.join('-')}-';
  }

  /// The running number after [prefix] in [number]; null if [number] does not
  /// start with [prefix] or what follows is not all digits.
  static int? runningNumber(String number, String prefix) {
    final value = AdmissionNumber.normalize(number);
    final head = AdmissionNumber.normalize(prefix);
    if (!value.startsWith(head)) return null;
    final rest = value.substring(head.length);
    if (rest.isEmpty || !RegExp(r'^[0-9]+$').hasMatch(rest)) return null;
    return int.tryParse(rest);
  }

  /// [prefix] followed by the next running number: one more than the highest
  /// in [existing] under that prefix, or `001` for the first. The width of the
  /// running number follows the existing numbers (at least 3 digits).
  static String suggest(String prefix, Iterable<String> existing) {
    final head = AdmissionNumber.normalize(prefix);
    var highest = 0;
    var width = 3;
    for (final number in existing) {
      final n = runningNumber(number, head);
      if (n == null) continue;
      if (n > highest) highest = n;
      final digits = AdmissionNumber.normalize(number).length - head.length;
      if (digits > width) width = digits;
    }
    return '$head${(highest + 1).toString().padLeft(width, '0')}';
  }

  /// A number without its running digits: `ADM-JULY26-DNE-` for
  /// `ADM-JULY26-DNE-024`.
  static String prefixOf(String number) =>
      AdmissionNumber.normalize(number).replaceFirst(RegExp(r'[0-9]+$'), '');

  /// The prefix the class already uses: the most common one among [numbers]
  /// (the later one on a tie). Null for an empty class, so the first student
  /// is typed or taken from the intake and track.
  static String? classPrefix(Iterable<String> numbers) {
    final counts = <String, int>{};
    String? best;
    for (final number in numbers) {
      final prefix = prefixOf(number);
      if (prefix.isEmpty) continue;
      final count = (counts[prefix] ?? 0) + 1;
      counts[prefix] = count;
      if (best == null ||
          count > counts[best]! ||
          (count == counts[best]! && prefix.compareTo(best) > 0)) {
        best = prefix;
      }
    }
    return best;
  }
}
