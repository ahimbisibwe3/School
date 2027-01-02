import 'package:shared_preferences/shared_preferences.dart';

/// What this phone reminds its owner about. Kept on the phone: the alarms are
/// set here too. On unless the person turns them off.
class ReminderSettings {
  /// How early, in minutes, a person may ask to be told.
  static const leadChoices = [5, 10, 15, 30, 60];

  static const _lessonsKey = 'reminders_lessons';
  static const _examsKey = 'reminders_exams';
  static const _activitiesKey = 'reminders_activities';
  static const _leadKey = 'reminders_lead';

  final bool lessons;
  final bool exams;
  final bool activities;
  final int leadMinutes;

  const ReminderSettings({
    this.lessons = true,
    this.exams = true,
    this.activities = true,
    this.leadMinutes = 15,
  });

  bool get anyOn => lessons || exams || activities;

  ReminderSettings copyWith({
    bool? lessons,
    bool? exams,
    bool? activities,
    int? leadMinutes,
  }) =>
      ReminderSettings(
        lessons: lessons ?? this.lessons,
        exams: exams ?? this.exams,
        activities: activities ?? this.activities,
        leadMinutes: leadMinutes ?? this.leadMinutes,
      );

  static Future<ReminderSettings> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final lead = prefs.getInt(_leadKey);
      return ReminderSettings(
        lessons: prefs.getBool(_lessonsKey) ?? true,
        exams: prefs.getBool(_examsKey) ?? true,
        activities: prefs.getBool(_activitiesKey) ?? true,
        leadMinutes: leadChoices.contains(lead) ? lead! : 15,
      );
    } catch (_) {
      return const ReminderSettings();
    }
  }

  Future<void> save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_lessonsKey, lessons);
    await prefs.setBool(_examsKey, exams);
    await prefs.setBool(_activitiesKey, activities);
    await prefs.setInt(_leadKey, leadMinutes);
  }
}
