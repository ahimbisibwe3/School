import 'package:material_ui/material_ui.dart';
import '../../../data/models/uhpab_registration.dart';
import '../../../widgets/common/action_stack.dart';

part 'registration_card_registration_card.dart';
part 'registration_card_papers.dart';

class _RegistrationCardState extends State<RegistrationCard> {
  late Set<String> _ticked = _savedIds();
  bool _dirty = false;

  Set<String> _savedIds() =>
      {for (final p in widget.saved?.papers ?? <RegisteredPaper>[]) p.subjectId};

  @override
  void didUpdateWidget(RegistrationCard old) {
    super.didUpdateWidget(old);
    // Follow the saved registration until the Registrar has changed a tick.
    if (!_dirty) _ticked = _savedIds();
  }

  @override
  Widget build(BuildContext context) {
    final papers = _papers;
    final editable = widget.canEdit && !widget.busy;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Registration for ${widget.classLabel}',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            Text(
              widget.saved == null
                  ? 'Not registered yet. Tick the papers UHPAB registered.'
                  : 'Saved. A paper left unticked is missed.',
            ),
            if (papers.isEmpty)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text('No papers to register for.'),
              ),
            for (final p in papers)
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                title: Text(p.subjectName),
                subtitle: Text(
                  'Year ${p.year}, Semester ${p.semester}'
                  '${p.retake ? ' · Retake' : ''}',
                ),
                value: _ticked.contains(p.subjectId),
                onChanged: editable
                    ? (value) => setState(() {
                          _dirty = true;
                          if (value == true) {
                            _ticked.add(p.subjectId);
                          } else {
                            _ticked.remove(p.subjectId);
                          }
                        })
                    : null,
              ),
            if (widget.canEdit && papers.isNotEmpty)
              ActionStack(
                children: [
                  TextButton(
                    onPressed: editable
                        ? () => setState(() {
                              _dirty = true;
                              _ticked = {for (final p in papers) p.subjectId};
                            })
                        : null,
                    child: const Text('Tick all'),
                  ),
                  OutlinedButton(
                    onPressed: editable && (_dirty || widget.saved == null)
                        ? _save
                        : null,
                    child: const Text('Save registration'),
                  ),
                ],
              ),
            if (!widget.canEdit)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text('You can view this but not change it.'),
              ),
          ],
        ),
      ),
    );
  }
}
