// ignore_for_file: invalid_use_of_protected_member
part of 'coursework_screen.dart';

extension _CourseworkFormBuildRow on _CourseworkScreenState {
  Widget _buildRow(CourseworkRow row) {
    final marks = row.marks;
    final saved = row.saved;
    final status = row.isChanged
        ? 'Not saved'
        : saved?.statusLabel ?? 'No marks yet';
    return Card(
      key: ValueKey(row.admissionNumber),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        row.name,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      Text('${row.admissionNumber} · $status'),
                    ],
                  ),
                ),
                if (_canEdit && (saved?.published ?? false))
                  IconButton(
                    icon: const Icon(Icons.undo),
                    tooltip: 'Recall this result',
                    onPressed: _busy ? null : () => _recall([row]),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            LayoutBuilder(
              builder: (context, constraints) => Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final part in kCourseworkParts)
                    SizedBox(
                      // Two fields across on a phone, more on wider screens.
                      width: constraints.maxWidth < 480
                          ? (constraints.maxWidth - 8) / 2
                          : 140,
                      child: TextField(
                        controller: row.fields[part.key],
                        enabled: _canEdit && !_busy,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        textInputAction: TextInputAction.next,
                        decoration: InputDecoration(
                          labelText: '${part.shortLabel} /${part.max}',
                          errorText: row.errorFor(part),
                        ),
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Total ${CourseworkMarks.format(marks.total)} / $kCourseworkMax'
              '${marks.isRetake ? ' · Retake' : ''}',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: marks.isRetake
                    ? Theme.of(context).colorScheme.error
                    : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
