// ignore_for_file: invalid_use_of_protected_member

part of 'admin_students_screen.dart';

extension _AdminStudentsBody on _AdminStudentsScreenState {
  List<Widget> _searchAndList() {
    return [
      StudentSearchBar(
        initialQuery: _query,
        onChanged: (q) => setState(() => _query = q),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
        child: Align(
          alignment: Alignment.centerLeft,
          child: Wrap(
            spacing: 8,
 runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              FilterChip(
                label: const Text('Show archived'),
                selected: _showArchived,
                onSelected: (on) => setState(() {
                  _showArchived = on;
                  _directory = null;
                }),
              ),
              InputChip(
                label: Text(
                  _classFilter == null
                      ? 'Class: any'
                      : '${_classFilter!.title} · '
                          'Year ${_classFilter!.year} Semester ${_classFilter!.semester}',
                ),
                onPressed: () async {
                  final group = await pickClass(context);
                  if (group != null && mounted) {
                    setState(() => _classFilter = group);
                  }
                },
                onDeleted: _classFilter == null
                    ? null
                    : () => setState(() => _classFilter = null),
              ),
              DropdownButton<StudentSort>(
                value: _sort,
                items: [
                  for (final sort in _sortChoices())
                    DropdownMenuItem(
                      value: sort,
                      child: Text('Sort: ${sort.label}'),
                    ),
                ],
                onChanged: (v) => setState(() => _sort = v ?? _sort),
              ),
              IconButton(
                tooltip: _sortDescending ? 'Descending' : 'Ascending',
                icon: Icon(
                  _sortDescending ? Icons.arrow_downward : Icons.arrow_upward,
                ),
                onPressed: () =>
                    setState(() => _sortDescending = !_sortDescending),
              ),
            ],
          ),
        ),
      ),
      const Divider(height: 1),
      Expanded(child: _buildStudentList()),
    ];
  }

  /// Balance is an amount, which the Registrar does not see.
  List<StudentSort> _sortChoices() => [
        for (final sort in StudentSort.values)
          if (sort != StudentSort.balance ||
              StaffAccess.of(context).isPrincipalLevel)
            sort,
      ];
}
