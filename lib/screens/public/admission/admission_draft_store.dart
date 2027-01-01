import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

typedef SavedDraft = ({Map<String, dynamic> form, int step});

/// Keeps a half-filled application on the phone, so closing the app does not
/// lose it. Failing to read or write is never an error for the applicant.
class AdmissionDraftStore {
  AdmissionDraftStore._();

  static const _key = 'admission_draft';
  static const maxAge = Duration(days: 30);

  static Future<void> save(Map<String, dynamic> form, int step) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _key,
        jsonEncode({
          'form': form,
          'step': step,
          'savedAt': DateTime.now().toIso8601String(),
        }),
      );
    } catch (_) {}
  }

  static Future<SavedDraft?> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final text = prefs.getString(_key);
      if (text == null) return null;
      final data = jsonDecode(text);
      final at = DateTime.tryParse('${data['savedAt']}');
      if (data is! Map || data['form'] is! Map || at == null) return null;
      if (DateTime.now().difference(at) > maxAge) {
        await prefs.remove(_key);
        return null;
      }
      return (
        form: (data['form'] as Map).cast<String, dynamic>(),
        step: (data['step'] as num?)?.toInt() ?? 0,
      );
    } catch (_) {
      return null;
    }
  }

  static Future<void> clear() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_key);
    } catch (_) {}
  }
}
