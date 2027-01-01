part of 'apply_screen.dart';

// ignore_for_file: invalid_use_of_protected_member

extension _ApplyLaterStepsMore on _ApplyScreenState {
  List<Widget> _gradesStep() => [
        _field(_form.previousSchool, 'Previous school attended'),
        _field(_form.indexNumber, 'UNEB index number'),
        _heading('Subject grades, as on your result slip'),
        for (final subject in _form.subjects)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: DropdownButtonFormField<String>(
              key: ValueKey(subject),
              initialValue: _form.grades[subject],
              decoration: InputDecoration(labelText: subject),
              items: [
                for (final g in kGrades)
                  DropdownMenuItem(value: g, child: Text(g)),
              ],
              onChanged: (g) {
                if (g != null) _form.grades[subject] = g;
              },
            ),
          ),
        Row(
          children: [
            Expanded(child: _field(_form.newSubject, 'Another subject')),
            IconButton(
              icon: const Icon(Icons.add),
              tooltip: 'Add subject',
              onPressed: _addSubject,
            ),
          ],
        ),
        _heading('Result slips and certificates (3 MB each, 6 MB in total)'),
        for (final document in _form.documents)
          ListTile(
            leading: const AppIcon(AppIcons.pageFacingUp),
            title: Text(document.name),
            trailing: IconButton(
              icon: const Icon(Icons.delete),
              tooltip: 'Remove',
              onPressed: () =>
                  setState(() => _form.documents.remove(document)),
            ),
          ),
        OutlinedButton.icon(
          onPressed: _pickDocument,
          icon: const AppIcon(AppIcons.paperclip),
          label: const Text('Attach a photo or PDF'),
        ),
      ];
}
