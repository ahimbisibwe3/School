part of 'entry_access.dart';

/// Works out the entry screen. A recognised device remembers its last answer,
/// so it still gets its Staff entry when it cannot check; any other device that
/// cannot check gets [EntryOptions.unchecked].
class EntryAccess {
  EntryAccess._();

  static const _prefsKey = 'entry_last_options';
  static const _wait = Duration(seconds: 6);

  /// [open] and [recognised] are injectable for tests; they return null when
  /// the answer could not be had.
  static Future<EntryOptions> load({
    Future<bool?> Function()? open,
    Future<bool?> Function()? recognised,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final isOpen = await _orNull(open ?? RegistrationRepository().fetchOpenOrNull);
    final isRecognised = await _orNull(recognised ?? _askWorker);

    if (isOpen != null && isRecognised != null) {
      final options = EntryOptions.decide(open: isOpen, recognised: isRecognised);
      if (isRecognised) {
        await prefs.setString(_prefsKey, options.encode());
      } else {
        await prefs.remove(_prefsKey);
      }
      return options;
    }
    return fallback(prefs.getString(_prefsKey));
  }

  /// What to show when the check failed, given what a recognised device kept.
  static EntryOptions fallback(String? remembered) =>
      EntryOptions.decode(remembered) ?? EntryOptions.unchecked;

  static Future<bool?> _askWorker() async {
    final api = DeviceAccessApi();
    try {
      return await api.isRecognised();
    } finally {
      api.close();
    }
  }

  static Future<bool?> _orNull(Future<bool?> Function() ask) async {
    try {
      return await ask().timeout(_wait);
    } catch (_) {
      return null;
    }
  }
}
