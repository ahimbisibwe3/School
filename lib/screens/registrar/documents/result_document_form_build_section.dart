// ignore_for_file: invalid_use_of_protected_member
part of 'result_document_screen.dart';

extension _ResultDocumentFormBuildSection on _ResultDocumentScreenState {
  Widget _buildSection(ResultSection section, TextStyle? headings) {
    return Column(
      key: ObjectKey(section),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Divider(height: 32),
        _field('Heading', section.heading, (v) => section.heading = v),
        for (final row in section.rows) _buildRow(section, row),
        TextButton.icon(
          onPressed: () {
            setState(() {
              _edited = true;
              section.rows.add(ResultRow());
            });
          },
          icon: const Icon(Icons.add),
          label: const Text('Add a course unit'),
        ),
        _field(
          'Summary line (for example the GPA)',
          section.summary,
          (v) => section.summary = v,
        ),
      ],
    );
  }

  Widget _buildRow(ResultSection section, ResultRow row) {
    Widget cell(String label, String value, void Function(String) onChanged) =>
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(right: 8),
            child: _field(label, value, onChanged),
          ),
        );
    return Card(
      key: ObjectKey(row),
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: _field(
                    'Course unit',
                    row.unit,
                    (v) => row.unit = v,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline),
                  tooltip: 'Remove from this document',
                  onPressed: () => setState(() {
                    _edited = true;
                    section.rows.remove(row);
                  }),
                ),
              ],
            ),
            Row(
              children: [
                cell('/40', row.coursework, (v) => row.coursework = v),
                cell('UHPAB', row.uhpab, (v) => row.uhpab = v),
                cell('Grade', row.grade, (v) => row.grade = v),
                cell('Points', row.points, (v) => row.points = v),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
