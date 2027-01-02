import 'package:shared_preferences/shared_preferences.dart';

/// How early this phone tells its owner. The alerts themselves are always on;
/// they are silenced only in the phone's own notification settings.
class ReminderSettings {
  /// How early, in minutes, a person may ask to be told.
  static const leadChoices = [5, 10, 15, 30, 60];

  static const _leadKey = 'reminders_lead';

  final int leadMinutes;

  const ReminderSettings({this.leadMinutes = 15});

  ReminderSettings copyWith({int? leadMinutes}) =>
      ReminderSettings(leadMinutes: leadMinutes ?? this.leadMinutes);

  static Future<ReminderSettings> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final lead = prefs.getInt(_leadKey);
      return ReminderSettings(
        leadMinutes: leadChoices.contains(lead) ? lead! : 15,
      );
    } catch (_) {
      return const ReminderSettings();
    }
  }

  Future<void> save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_leadKey, leadMinutes);
  }
}
