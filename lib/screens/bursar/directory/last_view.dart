import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/constants/academic_structure.dart';
import '../../../core/utils/student_listing.dart';
import '../../../data/models/student_entry.dart';

/// The set and class that were open, remembered on this device only. A new
/// install starts at the list of sets.
class LastView {
  final SetKey? set;
  final ProgramType? classType;
  const LastView(this.set, this.classType);

  static const LastView none = LastView(null, null);

  static String _key(bool readOnly) =>
      readOnly ? 'principal_students_last_view' : 'bursar_students_last_view';

  /// `series|set|class`, each part `-` when absent.
  static String encode(SetKey set, ProgramType? classType) =>
      '${set.series?.name ?? '-'}|${set.setNumber ?? '-'}|'
      '${classType?.name ?? '-'}';

  static LastView parse(String? raw) {
    if (raw == null) return none;
    final parts = raw.split('|');
    if (parts.length != 3) return none;
    ProgramSeries? series;
    for (final s in ProgramSeries.values) {
      if (s.name == parts[0]) series = s;
    }
    ProgramType? type;
    for (final t in ProgramType.values) {
      if (t.name == parts[2]) type = t;
    }
    return LastView(SetKey(series, num.tryParse(parts[1])), type);
  }

  static Future<LastView> load(bool readOnly) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return parse(prefs.getString(_key(readOnly)));
    } on Exception {
      return none;
    }
  }

  /// A null [set] means the list of sets is showing: nothing to remember.
  static Future<void> save(
    bool readOnly,
    SetKey? set,
    ProgramType? classType,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (set == null) {
        await prefs.remove(_key(readOnly));
      } else {
        await prefs.setString(_key(readOnly), encode(set, classType));
      }
    } on Exception {
      // Remembering is a convenience; the list still works.
    }
  }
}
