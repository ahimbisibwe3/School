// ignore_for_file: invalid_use_of_protected_member
part of 'coursework_settings_screen.dart';

extension _CourseworkSettingsScreenStateLoad on _CourseworkSettingsScreenState {
  Future<void> _load() async {
    try {
      final s = await _repo.load();
      if (!mounted) return;
      setState(() {
        _pass.text = CourseworkSettings.fmt(s.passPercent);
        _bands
          ..clear()
          ..addAll([
            for (final b in s.bands)
              _BandRow(b.grade, CourseworkSettings.fmt(b.min)),
          ]);
        _parts
          ..clear()
          ..addAll([
            for (final c in s.defaultComponents)
              _PartRow(c.label, CourseworkSettings.fmt(c.max)),
          ]);
        _perSubject = s.subjectComponents;
        _loaded = true;
      });
    } catch (e) {
      if (mounted) setState(() => _error = 'Could not load the settings.');
    }
  }

  String _key(String label, Set<String> used) {
    var base = label
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    if (base.isEmpty) base = 'part';
    var key = base;
    var n = 2;
    while (!used.add(key)) {
      key = '${base}_$n';
      n++;
    }
    return key;
  }

  CourseworkSettings? _build() {
    final pass = double.tryParse(_pass.text.trim());
    if (pass == null) {
      setState(() => _error = 'Enter the pass mark as a number.');
      return null;
    }
    final bands = <GradeBand>[];
    for (final r in _bands) {
      final min = double.tryParse(r.min.text.trim());
      if (min == null) {
        setState(() => _error = 'Every grade needs a start from 0 to 100.');
        return null;
      }
      bands.add(GradeBand(r.grade.text.trim(), min));
    }
    bands.sort((a, b) => a.min.compareTo(b.min));
    final used = <String>{};
    final parts = <CourseworkComponent>[];
    for (final r in _parts) {
      final max = double.tryParse(r.max.text.trim());
      if (max == null) {
        setState(() => _error = 'Every part needs a maximum mark.');
        return null;
      }
      parts.add(CourseworkComponent(
          _key(r.label.text, used), r.label.text.trim(), max));
    }
    return CourseworkSettings(
      passPercent: pass,
      bands: bands,
      defaultComponents: parts,
      subjectComponents: _perSubject,
    );
  }
}
