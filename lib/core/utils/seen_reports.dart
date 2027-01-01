import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The Directors' reports already opened on this phone, so the welcome screen
/// stops showing them. They stay on the Reports page. A new version has a new
/// id, so it shows again. [ids] is null until [load] has read the phone.
class SeenReports {
  static const _key = 'seen_director_reports';

  static final ValueNotifier<Set<String>?> ids = ValueNotifier(null);

  static Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      ids.value = {...?ids.value, ...?prefs.getStringList(_key)};
    } catch (_) {
      ids.value ??= {};
    }
  }

  static Future<void> mark(String id) async {
    await load();
    ids.value = {...?ids.value, id};
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_key, ids.value!.toList());
    } catch (_) {
      // It is only shown again.
    }
  }
}
