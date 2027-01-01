import 'package:material_ui/material_ui.dart';

import '../../core/errors/app_failure.dart';
import '../../data/services/student_account_api.dart';

part 'classwork_marks_screen_say.dart';

/// Marks for one piece of classwork: save, publish, share, delete.
class ClassworkMarksScreen extends StatefulWidget {
  final Map<String, dynamic> item;
  final List<Map<String, dynamic>> students;
  final bool canEdit;
  const ClassworkMarksScreen({
    super.key,
    required this.item,
    required this.students,
    required this.canEdit,
  });

  @override
  State<ClassworkMarksScreen> createState() => _ClassworkMarksScreenState();
}

class _ClassworkMarksScreenState extends State<ClassworkMarksScreen> {
  final _api = StudentAccountApi();
  late final Map<String, String> _typed = {
    for (final e in (widget.item['marks'] as Map).entries)
      e.key as String: '${e.value}',
  };
  late bool _published = widget.item['published'] == true;
  late String _share = widget.item['share'] as String? ?? '';
  bool _busy = false;

  @override
  void dispose() {
    _api.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final outOf = widget.item['outOf'];
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.item['title'] as String),
        actions: [
          if (widget.canEdit && !_published)
            IconButton(
              icon: const Icon(Icons.delete_outline),
              tooltip: 'Delete',
              onPressed: _busy
                  ? null
                  : () async {
                      final navigator = Navigator.of(context);
                      if (await _send({'action': 'delete'})) navigator.pop();
                    },
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_published) ...[
            const Text('Class performance is shown to'),
            const SizedBox(height: 8),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: '', label: Text('Only me')),
                ButtonSegment(value: 'class', label: Text('Class')),
                ButtonSegment(value: 'everyone', label: Text('Everyone')),
              ],
              selected: {_share},
              onSelectionChanged: !widget.canEdit || _busy
                  ? null
                  : (value) async {
                      final share = value.first;
                      if (await _send({'action': 'share', 'share': share}) &&
                          mounted) {
                        setState(() => _share = share);
                      }
                    },
            ),
            const SizedBox(height: 16),
          ],
          for (final s in widget.students)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: TextFormField(
                key: ValueKey(s['number']),
                initialValue: _typed[s['number']] ?? '',
                enabled: widget.canEdit && !_busy,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: '${s['name']} · ${s['number']}',
                  suffixText: '/ $outOf',
                ),
                onChanged: (v) => _typed[s['number'] as String] = v,
              ),
            ),
        ],
      ),
      bottomNavigationBar: !widget.canEdit
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _busy
                            ? null
                            : () async {
                                if (await _save() && mounted) _say('Saved.');
                              },
                        child: const Text('Save'),
                      ),
                    ),
                    if (!_published) ...[
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton(
                          onPressed: _busy ? null : _publish,
                          child: const Text('Publish'),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
    );
  }
}
