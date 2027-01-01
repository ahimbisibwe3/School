// ignore_for_file: invalid_use_of_protected_member
part of 'subject_parts_screen.dart';

extension _SubjectPartsScreenStateSave on _SubjectPartsScreenState {
  Future<void> _save({required bool useDefault}) async {
    final settings = _settings;
    if (settings == null) return;
    final next = {...settings.subjectComponents};
    if (useDefault) {
      next.remove(widget.subjectId);
    } else {
      final used = <String>{};
      final parts = <CourseworkComponent>[];
      for (final r in _rows) {
        final max = double.tryParse(r.max.text.trim());
        if (max == null) {
          setState(() => _error = 'Every part needs a maximum mark.');
          return;
        }
        var key = r.label.text
            .trim()
            .toLowerCase()
            .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
            .replaceAll(RegExp(r'^_+|_+$'), '');
        if (key.isEmpty) key = 'part';
        final base = key;
        var n = 2;
        while (!used.add(key)) {
          key = '${base}_$n';
          n++;
        }
        parts.add(CourseworkComponent(key, r.label.text.trim(), max));
      }
      next[widget.subjectId] = parts;
    }
    final updated = CourseworkSettings(
      passPercent: settings.passPercent,
      bands: settings.bands,
      defaultComponents: settings.defaultComponents,
      subjectComponents: next,
    );
    final problem = updated.validate();
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }
    if (!await _confirmChange()) return;
    if (!mounted) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await _repo.save(updated);
      if (mounted) Navigator.of(context).pop(true);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Could not save. Only the Registrar can '
            'change these settings.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<bool> _confirmChange() async =>
      await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Save these changes?'),
          content: const Text('Marks not yet published follow the new '
              'settings. Published results keep the parts, pass mark and '
              'grade they were given.'),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel')),
            TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Save')),
          ],
        ),
      ) ??
      false;
}
