part of 'release_report_screen.dart';

extension _ReleaseReportScreenStateLoadFiguresTypedFigures on _ReleaseReportScreenState {
  /// The lines as typed, or a message saying what is wrong with them.
  (Map<String, dynamic>?, String?) _typedFigures() {
    final out = <String, dynamic>{};
    for (final l in _lines) {
      final name = l.name.text.trim();
      if (name.isEmpty || name.length > 60) {
        return (null, 'Every line needs a name of up to 60 characters.');
      }
      if (name.contains('/') || name.startsWith('__')) {
        return (null, 'A line name cannot hold a slash or start with __.');
      }
      if (out.containsKey(name)) return (null, 'Two lines are named "$name".');
      if (l.isText) {
        final text = l.value.text.trim();
        if (text.isEmpty || text.length > 120) {
          return (null, 'Value "$name" needs text of up to 120 characters.');
        }
        out[name] = text;
        continue;
      }
      final number = int.tryParse(l.value.text.trim().replaceAll(',', ''));
      if (number == null || number < 0) {
        return (null, 'Line "$name" needs a whole number, 0 or more.');
      }
      out[name] = number;
    }
    if (out.isEmpty) return (null, 'Add at least one record or value to report.');
    return (out, null);
  }

  /// What differs from the counted figures, for the Directors to see.
  List<String> _adjustments(Map<String, dynamic> typed) => [
        for (final e in typed.entries)
          if (!_counted.containsKey(e.key))
            '${e.key} (added)'
          else if (_counted[e.key] != e.value)
            '${e.key} (edited)',
        for (final k in _counted.keys)
          if (!typed.containsKey(k)) '$k (removed)',
      ];
}
