import 'package:material_ui/material_ui.dart';

import '../../core/errors/app_failure.dart';
import '../../data/services/student_account_api.dart';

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

  void _say(String message) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(message)));

  Future<bool> _send(Map<String, Object> body) async {
    setState(() => _busy = true);
    try {
      await _api.classworkChange({'id': widget.item['id'] as String, ...body});
      return true;
    } on AppFailure catch (e) {
      if (mounted) _say(e.message);
      return false;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// The typed marks, or null when one of them is not a valid number.
  Map<String, num>? _marks() {
    final outOf = widget.item['outOf'] as num;
    final marks = <String, num>{};
    for (final e in _typed.entries) {
      if (e.value.trim().isEmpty) continue;
      final mark = num.tryParse(e.value.trim());
      if (mark == null || mark < 0 || mark > outOf) return null;
      marks[e.key] = mark;
    }
    return marks;
  }

  Future<bool> _save() async {
    final marks = _marks();
    if (marks == null) {
      _say('Marks must be from 0 to ${widget.item['outOf']}.');
      return false;
    }
    return _send({'action': 'marks', 'marks': marks});
  }

  Future<void> _publish() async {
    if (!await _save() || !mounted) return;
    if (await _send({'action': 'publish'}) && mounted) {
      setState(() => _published = true);
      _say('Published. Each student sees their own mark.');
    }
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
