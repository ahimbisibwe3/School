// ignore_for_file: invalid_use_of_protected_member
part of 'result_document_screen.dart';

extension _ResultDocumentFormBuildForm on _ResultDocumentScreenState {
  Widget _buildForm(ResultDocument document) {
    final classes = ResultDocument.classes(_coursework, _uhpab);
    final headings = Theme.of(context).textTheme.titleMedium;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.existing == null)
          DropdownButtonFormField<(int, int)?>(
          key: ValueKey('kind $_version'),
          initialValue: _only,
          decoration: const InputDecoration(labelText: 'Document'),
          items: [
            const DropdownMenuItem(value: null, child: Text('Transcript')),
            for (final c in classes)
              DropdownMenuItem(
                value: c,
                child: Text('Result slip: Year ${c.$1}, Semester ${c.$2}'),
              ),
          ],
          onChanged: _choose,
        ),
        const SizedBox(height: 8),
        const Text(
          'Filled from published results. Edits change this PDF only. '
          'Results are held for students with unpaid fees; check with the '
          'Bursar before handing it over.',
        ),
        Column(
          key: ValueKey(_version),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: const Text('School heading, signatures and note'),
              // Keeps typed text while closed.
              maintainState: true,
              children: [
                Text(
                  document.wording['accreditation']!.isEmpty
                      ? 'No accreditation line: the Leading Director has not '
                          'verified any school code.'
                      : document.wording['accreditation']!,
                ),
                for (final entry in DocumentTemplate.labels.entries)
                  if (!entry.key.endsWith('Title') &&
                      entry.key != 'accreditation')
                    _field(
                      entry.value,
                      document.wording[entry.key] ?? '',
                      (v) => document.wording[entry.key] = v,
                      maxLength: DocumentTemplate.maxLength,
                    ),
              ],
            ),
            _field(
              'Title',
              document.title,
              (v) => document.title = v,
              maxLength: DocumentTemplate.maxLength,
            ),
            OutlinedButton.icon(
              onPressed: _busy || !_canSaveTemplate ? null : _saveTemplate,
              icon: const Icon(Icons.save),
              label: const Text('Save heading and title as the template'),
            ),
            const SizedBox(height: 16),
            Text('Student details', style: headings),
            for (final detail in document.details)
              _field(detail.label, detail.value, (v) => detail.value = v),
            if (document.sections.isEmpty)
              const Padding(
                padding: EdgeInsets.only(top: 16),
                child: Text('No published results yet.'),
              ),
            for (final section in document.sections)
              _buildSection(section, headings),
            TextButton.icon(
              onPressed: () => _change(
                () => setState(
                  () => document.sections.add(
                    ResultSection(heading: 'New section', rows: [ResultRow()]),
                  ),
                ),
              ),
              icon: const Icon(Icons.add),
              label: const Text('Add a section'),
            ),
          ],
        ),
      ],
    );
  }
}
