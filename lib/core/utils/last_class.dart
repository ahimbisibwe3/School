import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../data/models/subject.dart';
import '../constants/academic_structure.dart';

/// The class (and course unit) a Registrar screen was last used for, kept on
/// this phone so the screen opens there. Only a starting point: the Registrar
/// can pick anything else, and nothing here is sent anywhere.
class LastClass {
  final ProgramType track;
  final int year;
  final int semester;

  /// Null for a screen that only holds a class, such as a timetable.
  final String? subjectId;

  const LastClass(this.track, this.year, this.semester, [this.subjectId]);

  static String _key(String screen) => 'last_class_$screen';

  static Future<void> saveSubject(String screen, Subject s) =>
      save(screen, LastClass(s.programType, s.year, s.semester, s.id));

  static Future<void> save(String screen, LastClass last) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _key(screen),
        jsonEncode({
          'track': last.track.name,
          'year': last.year,
          'semester': last.semester,
          if (last.subjectId != null) 'subject': last.subjectId,
        }),
      );
    } catch (_) {
      // Not remembered this time; nothing depends on it.
    }
  }

  /// Null when nothing is kept, or what is kept is no longer a class.
  static Future<LastClass?> read(String screen) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key(screen));
      if (raw == null) return null;
      final data = jsonDecode(raw);
      if (data is! Map) return null;
      final track = ProgramType.values
          .where((p) => p.name == data['track'])
          .firstOrNull;
      final year = data['year'];
      final semester = data['semester'];
      if (track == null || year is! int || semester is! int) return null;
      final subject = data['subject'];
      return LastClass(track, year, semester, subject is String ? subject : null);
    } catch (_) {
      return null;
    }
  }
}
