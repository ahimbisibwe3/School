import 'package:material_ui/material_ui.dart';

import '../../../data/models/coursework_settings.dart';
import '../../../data/models/coursework_sheet.dart';
import '../../../data/repositories/coursework_settings_repository.dart';
import '../../../data/repositories/coursework_sheet_repository.dart';

part 'tutor_marks_screen_sheet.dart';
part 'tutor_marks_screen_summary.dart';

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
                        width: 130,
                        child: TextField(
                          controller: _controllers[s.admissionNumber]![c.key],
                          enabled: editable,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          onChanged: (_) => setState(() {}),
                          decoration: InputDecoration(
                            // The maximum is a suffix, so the label is not cut
                            // down to "Coursework /…" in a narrow field.
                            labelText: c.label,
                            suffixText: '/ ${CourseworkSettings.fmt(c.max)}',
                            floatingLabelBehavior: FloatingLabelBehavior.always,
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
