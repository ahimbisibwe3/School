// ignore_for_file: invalid_use_of_protected_member
part of 'bulk_students_screen.dart';

extension _BulkStudentsScreenStateBody on _BulkStudentsScreenState {
  Widget _body(List<StudentEntry> shown) {
    _lastShown = shown;
    final chosen = _chosen(shown).length;
    return ListView(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: SegmentedButton<_Sort>(
            showSelectedIcon: false,
            segments: [
              const ButtonSegment(value: _Sort.name, label: Text('A to Z')),
              const ButtonSegment(value: _Sort.tuition, label: Text('Tuition')),
              ButtonSegment(
                value: _Sort.performance,
                label: const Text('Marks'),
                enabled: widget.group != null,
              ),
            ],
            selected: {_sort},
            onSelectionChanged: (s) {
              setState(() => _sort = s.first);
              if (s.first == _Sort.performance) _loadMarks();
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Wrap(
            spacing: 8,
            children: [
              ChoiceChip(
                label: const Text('All'),
                selected: _only == null,
                onSelected: (_) => setState(() => _only = null),
              ),
              for (final status in FeeStatus.values.reversed)
                ChoiceChip(
                  label: Text(status.label),
                  selected: _only == status,
                  onSelected: (_) => setState(() => _only = status),
                ),
            ],
          ),
        ),
        if (_marksLoading) const LinearProgressIndicator(),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 8, 0),
          child: Row(
            children: [
              Expanded(child: Text('$chosen of ${shown.length} marked')),
              TextButton(
                onPressed: shown.isEmpty
                    ? null
                    : () => setState(() {
                          _selected.addAll([for (final e in shown) e.student!.id]);
                        }),
                child: const Text('Mark all'),
              ),
              TextButton(
                onPressed: chosen == 0
                    ? null
                    : () => setState(() {
                          _selected.removeAll([for (final e in shown) e.student!.id]);
                        }),
                child: const Text('Clear'),
              ),
            ],
          ),
        ),
        if (shown.isEmpty)
          const AppEmptyState(
            icon: Icons.groups_outlined,
            title: 'No students here',
            message: 'No student matches. Try another tuition status.',
          ),
        for (final e in shown) _row(e),
        const SizedBox(height: 88),
      ],
    );
  }
}
