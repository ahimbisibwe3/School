// ignore_for_file: invalid_use_of_protected_member
part of 'admin_structure_screen.dart';

extension _StructureListsHeading on _AdminStructureScreenState {
  Widget _heading(String text) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
        child: Text(text, style: Theme.of(context).textTheme.titleMedium),
      );

  /// The catalogue units this class does not have yet.
  List<Widget> _buildStandardUnits(List<CourseUnit> missing) {
    final chosen = {
      for (final unit in missing)
        if (!_skipped.contains(unit.code))
          unit: _renamed[unit.code] ?? unit.subjectName,
    };
    return [
      _heading('Standard course units'),
      for (final unit in missing)
        CheckboxListTile(
          controlAffinity: ListTileControlAffinity.leading,
          value: !_skipped.contains(unit.code),
          onChanged: _isSubmitting
              ? null
              : (ticked) => setState(() {
                    ticked == true
                        ? _skipped.remove(unit.code)
                        : _skipped.add(unit.code);
                  }),
          title: Text(_renamed[unit.code] ?? unit.subjectName),
          secondary: IconButton(
            icon: const Icon(Icons.edit),
            tooltip: 'Change before adding',
            onPressed: _isSubmitting
                ? null
                : () async {
                    final name = await _askName(
                      _renamed[unit.code] ?? unit.subjectName,
                    );
                    if (name != null && mounted) {
                      setState(() => _renamed[unit.code] = name);
                    }
                  },
          ),
        ),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
        child: FilledButton.icon(
          onPressed: _isSubmitting || chosen.isEmpty
              ? null
              : () => _addUnits(chosen),
          icon: const Icon(Icons.playlist_add_check),
          label: Text('Add selected subjects (${chosen.length})'),
        ),
      ),
    ];
  }
}
