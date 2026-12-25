import 'package:material_ui/material_ui.dart';

import '../../../data/models/coursework_settings.dart';
import '../../../data/repositories/coursework_settings_repository.dart';

/// The Registrar sets the pass mark, the grades from failure to A+ and the
/// parts coursework is marked in. They can change them whenever the school's
/// guidelines change; published results keep the grade they were given.
class CourseworkSettingsScreen extends StatefulWidget {
  const CourseworkSettingsScreen({super.key});

  @override
  State<CourseworkSettingsScreen> createState() =>
      _CourseworkSettingsScreenState();
}

class _BandRow {
  final grade = TextEditingController();
  final min = TextEditingController();
  _BandRow(String g, String m) {
    grade.text = g;
    min.text = m;
  }
}

class _PartRow {
  final label = TextEditingController();
  final max = TextEditingController();
  _PartRow(String l, String m) {
    label.text = l;
    max.text = m;
  }
}

class _CourseworkSettingsScreenState extends State<CourseworkSettingsScreen> {
  final _repo = CourseworkSettingsRepository();
  final _pass = TextEditingController();
  final _bands = <_BandRow>[];
  final _parts = <_PartRow>[];
  Map<String, List<CourseworkComponent>> _perSubject = const {};
  bool _loaded = false;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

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

  Future<void> _save() async {
    final settings = _build();
    if (settings == null) return;
    final problem = settings.validate();
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }
    if (!await _confirmChange()) return;
    if (!mounted) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final messenger = ScaffoldMessenger.of(context);
    try {
      await _repo.save(settings);
      messenger.showSnackBar(const SnackBar(content: Text('Settings saved.')));
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        setState(() => _error = 'Could not save. Only the Registrar can '
            'change these settings.');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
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

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Coursework settings')),
      body: !_loaded
          ? Center(child: Text(_error ?? 'Loading...'))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text('Pass mark', style: text.titleMedium),
                const SizedBox(height: 8),
                TextField(
                  controller: _pass,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Pass mark (% of the total)',
                    helperText: 'Below this, a student retakes the subject.',
                  ),
                ),
                const SizedBox(height: 24),
                Text('Grades', style: text.titleMedium),
                Text('From failure up to the top grade. Each starts at the '
                    'percentage you give; the lowest starts at 0.',
                    style: text.bodySmall),
                for (var i = 0; i < _bands.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Row(children: [
                      Expanded(
                        child: TextField(
                          controller: _bands[i].grade,
                          decoration:
                              const InputDecoration(labelText: 'Grade'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          controller: _bands[i].min,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          decoration: const InputDecoration(
                              labelText: 'Starts at %'),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Remove',
                        icon: const Icon(Icons.remove_circle_outline),
                        onPressed: _bands.length <= 1
                            ? null
                            : () => setState(() => _bands.removeAt(i)),
                      ),
                    ]),
                  ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: _bands.length >= 15
                        ? null
                        : () => setState(() => _bands.add(_BandRow('', ''))),
                    icon: const Icon(Icons.add),
                    label: const Text('Add a grade'),
                  ),
                ),
                const SizedBox(height: 16),
                Text('Coursework parts', style: text.titleMedium),
                Text('What each subject is marked in, unless you give a '
                    'subject its own parts. The total is the sum of the '
                    'maximums.', style: text.bodySmall),
                for (var i = 0; i < _parts.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Row(children: [
                      Expanded(
                        flex: 2,
                        child: TextField(
                          controller: _parts[i].label,
                          decoration: const InputDecoration(labelText: 'Part'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          controller: _parts[i].max,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          decoration:
                              const InputDecoration(labelText: 'Out of'),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Remove',
                        icon: const Icon(Icons.remove_circle_outline),
                        onPressed: _parts.length <= 1
                            ? null
                            : () => setState(() => _parts.removeAt(i)),
                      ),
                    ]),
                  ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: _parts.length >= 10
                        ? null
                        : () => setState(() => _parts.add(_PartRow('', ''))),
                    icon: const Icon(Icons.add),
                    label: const Text('Add a part'),
                  ),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 8),
                  Text(_error!,
                      style: TextStyle(color: Theme.of(context).colorScheme.error)),
                ],
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: _saving ? null : _save,
                  child: Text(_saving ? 'Saving...' : 'Save settings'),
                ),
              ],
            ),
    );
  }
}
