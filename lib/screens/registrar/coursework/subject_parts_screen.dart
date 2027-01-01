import 'package:material_ui/material_ui.dart';

import '../../../data/models/coursework_settings.dart';
import '../../../data/repositories/coursework_settings_repository.dart';

part 'subject_parts_screen_save.dart';

/// The parts one subject is marked in. Without its own list a subject uses
/// the default parts from the coursework settings. Only drafts follow a
/// change; published results keep the parts they were given.
class SubjectPartsScreen extends StatefulWidget {
  final String subjectId;
  final String subjectName;
  const SubjectPartsScreen(
      {super.key, required this.subjectId, required this.subjectName});

  @override
  State<SubjectPartsScreen> createState() => _SubjectPartsScreenState();
}

class _Row {
  final label = TextEditingController();
  final max = TextEditingController();
  _Row(String l, String m) {
    label.text = l;
    max.text = m;
  }
}

class _SubjectPartsScreenState extends State<SubjectPartsScreen> {
  final _repo = CourseworkSettingsRepository();
  final _rows = <_Row>[];
  CourseworkSettings? _settings;
  bool _own = false;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _repo.load().then((s) {
      if (!mounted) return;
      setState(() {
        _settings = s;
        _own = s.subjectComponents.containsKey(widget.subjectId);
        for (final c in s.componentsFor(widget.subjectId)) {
          _rows.add(_Row(c.label, CourseworkSettings.fmt(c.max)));
        }
      });
    }).catchError((_) {
      if (mounted) setState(() => _error = 'Could not load the settings.');
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Parts: ${widget.subjectName}')),
      body: _settings == null
          ? Center(child: Text(_error ?? 'Loading...'))
          : ListView(padding: const EdgeInsets.all(16), children: [
              Text(_own
                  ? 'This subject has its own parts.'
                  : 'This subject uses the default parts. Change them below '
                      'to give it its own.'),
              for (var i = 0; i < _rows.length; i++)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Row(children: [
                    Expanded(
                      flex: 2,
                      child: TextField(
                        controller: _rows[i].label,
                        decoration: const InputDecoration(labelText: 'Part'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: _rows[i].max,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration: const InputDecoration(labelText: 'Out of'),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Remove',
                      icon: const Icon(Icons.remove_circle_outline),
                      onPressed: _rows.length <= 1
                          ? null
                          : () => setState(() => _rows.removeAt(i)),
                    ),
                  ]),
                ),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: _rows.length >= 10
                      ? null
                      : () => setState(() => _rows.add(_Row('', ''))),
                  icon: const Icon(Icons.add),
                  label: const Text('Add a part'),
                ),
              ),
              if (_error != null)
                Text(_error!,
                    style: TextStyle(color: Theme.of(context).colorScheme.error)),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: _busy ? null : () => _save(useDefault: false),
                child: const Text('Save parts for this subject'),
              ),
              if (_own)
                TextButton(
                  onPressed: _busy ? null : () => _save(useDefault: true),
                  child: const Text('Use the default parts again'),
                ),
            ]),
    );
  }
}
