import 'package:material_ui/material_ui.dart';

import '../../../data/models/circular.dart';
import 'wording_form.dart';

/// For a student's own circular: which bio rows it shows and which sections
/// are left out. The bio values are filled from the records when the
/// circular is given to him.
class StudentOptions extends StatelessWidget {
  final WordingForm form;
  final bool editable;
  final VoidCallback onChanged;

  const StudentOptions({
    super.key,
    required this.form,
    required this.editable,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.titleSmall;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Divider(height: 32),
        Text('Details shown about the student', style: style),
        for (final e in Circular.bioFields.entries)
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(e.value),
            value: form.bio[e.key] ?? false,
            onChanged: editable
                ? (v) {
                    form.bio[e.key] = v;
                    onChanged();
                  }
                : null,
          ),
        const SizedBox(height: 8),
        Text('Parts of the circular', style: style),
        for (final e in Circular.sections.entries)
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(e.value),
            value: !form.hidden.contains(e.key),
            onChanged: editable
                ? (v) {
                    if (v) {
                      form.hidden.remove(e.key);
                    } else if (!form.hidden.contains(e.key)) {
                      form.hidden.add(e.key);
                    }
                    onChanged();
                  }
                : null,
          ),
      ],
    );
  }
}
