// ignore_for_file: invalid_use_of_protected_member
part of 'bulk_students_screen.dart';

extension _BulkStudentsScreenStateBody on _BulkStudentsScreenState {
  Widget _body(List<StudentEntry> shown) {
    final chosen = _chosen(_everyone).length;
    return ListView(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: TextFormField(
            initialValue: _query,
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search),
              hintText: 'Search name, number, course or set',
              border: OutlineInputBorder(),
            ),
            onChanged: (v) => setState(() => _query = v),
          ),
        ),
        _label('Sort by'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Wrap(
            spacing: 8,
            children: [
              for (final sort in _Sort.values)
                ChoiceChip(
                  label: Text(sort.label),
                  selected: _sort == sort,
                  onSelected: (_) {
                    setState(() => _sort = sort);
                    if (sort == _Sort.performance) _loadMarks();
                  },
                ),
            ],
          ),
        ),
        _label('Tuition status'),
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
              Expanded(child: Text('$chosen marked · ${shown.length} shown')),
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
                          _selected.clear();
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
            message: 'No student matches. Try another search or tuition status.',
          ),
        ..._rows(shown),
        const SizedBox(height: 88),
      ],
    );
  }

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
        child: Text(text, style: Theme.of(context).textTheme.labelLarge),
      );

  /// The students, with a heading over each group that marks the whole group.
  List<Widget> _rows(List<StudentEntry> shown) {
    final groups = <String, List<String>>{};
    for (final e in shown) {
      final heading = _heading(e);
      if (heading != null) {
        groups.putIfAbsent(heading, () => []).add(e.student!.id);
      }
    }
    final rows = <Widget>[];
    String? last;
    for (final e in shown) {
      final heading = _heading(e);
      if (heading != null && heading != last) {
        final ids = groups[heading]!;
        rows.add(ListTile(
          title: Text('$heading (${ids.length})',
              style: Theme.of(context).textTheme.titleMedium),
          trailing: TextButton(
            onPressed: _busy ? null : () => setState(() => _selected.addAll(ids)),
            child: const Text('Mark group'),
          ),
        ));
        last = heading;
      }
      rows.add(_row(e));
    }
    return rows;
  }
}
