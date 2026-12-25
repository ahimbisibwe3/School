import 'package:material_ui/material_ui.dart';

import '../../../data/models/coursework_settings.dart';
import '../../../data/models/coursework_sheet.dart';
import '../../../data/repositories/coursework_settings_repository.dart';
import '../../../data/repositories/coursework_sheet_repository.dart';

/// A tutor enters the marks of one class in one subject. The percentage, the
/// grade and any retake are worked out as marks are typed, from the
/// Registrar's settings. Submitting sends the marks to the Registrar; the
/// tutor can change them again only if the Registrar sends them back.
class TutorMarksScreen extends StatefulWidget {
  final CourseworkSheet sheet;
  const TutorMarksScreen({super.key, required this.sheet});

  @override
  State<TutorMarksScreen> createState() => _TutorMarksScreenState();
}

class _TutorMarksScreenState extends State<TutorMarksScreen> {
  final _repo = CourseworkSheetRepository();
  final _controllers = <String, Map<String, TextEditingController>>{};
  Map<String, TutorMark> _saved = {};
  CourseworkSettings _settings = CourseworkSettings.defaults;
  bool _busy = false;
  bool _filled = false;

  CourseworkSheet get sheet => widget.sheet;

  @override
  void initState() {
    super.initState();
    for (final s in sheet.roster) {
      _controllers[s.admissionNumber] = {
        for (final c in sheet.components) c.key: TextEditingController(),
      };
    }
    CourseworkSettingsRepository().load().then((v) {
      if (mounted) setState(() => _settings = v);
    }).catchError((_) {});
    _repo.watchMarks(sheet).listen((marks) {
      if (!mounted) return;
      setState(() {
        _saved = marks;
        // Fill the boxes once, so typing is never overwritten.
        if (!_filled) {
          _filled = true;
          marks.forEach((admission, mark) {
            mark.marks.forEach((key, v) {
              _controllers[admission]?[key]?.text =
                  CourseworkSettings.fmt(v);
            });
          });
        }
      });
    });
  }

  @override
  void dispose() {
    for (final row in _controllers.values) {
      for (final c in row.values) {
        c.dispose();
      }
    }
    super.dispose();
  }

  bool _editable(String admission) =>
      (_saved[admission]?.status ?? MarkStatus.draft).tutorCanEdit;

  /// The numbers typed for one student; null if any box is invalid.
  Map<String, double>? _marksOf(String admission) {
    final out = <String, double>{};
    for (final c in sheet.components) {
      final text = _controllers[admission]![c.key]!.text.trim();
      if (text.isEmpty) continue;
      if (CourseworkSettings.errorFor(c, text) != null) return null;
      out[c.key] = double.parse(text);
    }
    return out;
  }

  Future<void> _save({required bool submit}) async {
    final messenger = ScaffoldMessenger.of(context);
    final toWrite = <String, Map<String, double>>{};
    var incomplete = 0;
    for (final s in sheet.roster) {
      if (!_editable(s.admissionNumber)) continue;
      final marks = _marksOf(s.admissionNumber);
      if (marks == null) {
        messenger.showSnackBar(SnackBar(
            content: Text('Check the marks for ${s.name}.')));
        return;
      }
      if (marks.isEmpty) continue;
      final complete = sheet.components.every((c) => marks.containsKey(c.key));
      if (submit && !complete) {
        incomplete++;
        continue;
      }
      toWrite[s.admissionNumber] = marks;
    }
    if (submit && incomplete > 0) {
      messenger.showSnackBar(SnackBar(
          content: Text('$incomplete student${incomplete == 1 ? ' has' : 's have'} '
              'marks missing. Complete them to submit.')));
      return;
    }
    if (toWrite.isEmpty) {
      messenger.showSnackBar(
          const SnackBar(content: Text('There are no marks to save.')));
      return;
    }
    if (submit && !await _confirmSubmit(toWrite.length)) return;
    setState(() => _busy = true);
    try {
      await _repo.saveMarks(sheet, toWrite, submit: submit, existing: _saved);
      messenger.showSnackBar(SnackBar(
          content: Text(submit
              ? 'Sent to the Registrar.'
              : 'Draft saved.')));
    } catch (e) {
      messenger.showSnackBar(
          const SnackBar(content: Text('Could not save. Check your connection.')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<bool> _confirmSubmit(int count) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Send to the Registrar?'),
        content: Text('$count student${count == 1 ? '' : 's'} will go to the '
            'Registrar. You can change them only if the Registrar sends them '
            'back.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Send')),
        ],
      ),
    );
    return ok ?? false;
  }

  String _summary(String admission) {
    final marks = _marksOf(admission);
    if (marks == null || marks.isEmpty) return '';
    final grade = _settings.gradeFor(marks, sheet.subjectId);
    if (grade == null) return '';
    final pct = CourseworkSettings.fmt(_settings.percentOf(marks, sheet.subjectId));
    return '$pct% · $grade${_settings.isRetake(marks, sheet.subjectId) ? ' · Retake' : ''}';
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(sheet.title)),
      body: Column(children: [
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.all(12),
            itemCount: sheet.roster.length,
            separatorBuilder: (_, __) => const Divider(),
            itemBuilder: (context, i) {
              final s = sheet.roster[i];
              final saved = _saved[s.admissionNumber];
              final editable = _editable(s.admissionNumber);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(s.name, style: text.titleSmall),
                  Text(s.admissionNumber, style: text.bodySmall),
                  if (saved != null && !editable)
                    Text(
                        saved.status == MarkStatus.accepted
                            ? 'Taken by the Registrar'
                            : 'Sent to the Registrar',
                        style: text.bodySmall),
                  if (saved?.status == MarkStatus.returned &&
                      saved!.note.isNotEmpty)
                    Text('Sent back: ${saved.note}',
                        style: text.bodySmall?.copyWith(
                            color: Theme.of(context).colorScheme.error)),
                  const SizedBox(height: 6),
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    for (final c in sheet.components)
                      SizedBox(
                        width: 110,
                        child: TextField(
                          controller: _controllers[s.admissionNumber]![c.key],
                          enabled: editable,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          onChanged: (_) => setState(() {}),
                          decoration: InputDecoration(
                            labelText:
                                '${c.label} /${CourseworkSettings.fmt(c.max)}',
                            errorText: CourseworkSettings.errorFor(
                                c,
                                _controllers[s.admissionNumber]![c.key]!.text),
                            isDense: true,
                          ),
                        ),
                      ),
                  ]),
                  if (_summary(s.admissionNumber).isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(_summary(s.admissionNumber),
                          style: text.bodyMedium),
                    ),
                ],
              );
            },
          ),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _busy ? null : () => _save(submit: false),
                  child: const Text('Save draft'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: _busy ? null : () => _save(submit: true),
                  child: const Text('Send to Registrar'),
                ),
              ),
            ]),
          ),
        ),
      ]),
    );
  }
}
