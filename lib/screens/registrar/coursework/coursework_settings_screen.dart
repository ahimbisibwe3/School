import 'package:material_ui/material_ui.dart';

import '../../../data/models/coursework_settings.dart';
import '../../../data/repositories/coursework_settings_repository.dart';

part 'coursework_settings_screen_load.dart';
part 'coursework_settings_screen_save.dart';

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
