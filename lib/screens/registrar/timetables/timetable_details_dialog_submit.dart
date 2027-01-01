// ignore_for_file: invalid_use_of_protected_member
part of 'timetable_details_dialog.dart';

extension _DetailsDialogStateSubmit on _DetailsDialogState {
  void _submit() {
    final title = _title.text.trim();
    if (title.length < 3) {
      setState(() => _titleError = 'Enter a title (at least 3 characters)');
      return;
    }
    final track =
        ProgramType.values.where((p) => p.name == _programType).firstOrNull;
    if (track != null && _yearNo > 0 && _semester > 0) {
      LastClass.save('timetable', LastClass(track, _yearNo, _semester));
    }
    Navigator.of(context).pop(
      widget.timetable.copyWith(
        title: title,
        subtitle: _subtitle.text.trim(),
        academicYear: _year.text.trim(),
        type: _type,
        audience: _audience,
        programType: _programType,
        year: _yearNo,
        semester: _semester,
      ),
    );
  }

  /// A drop-down; rebuilt when its value changes from elsewhere (resets).
  Widget _dropdown<T>({
    required String label,
    required List<T> values,
    required T selected,
    required String Function(T) text,
    required void Function(T) onSelected,
  }) {
    return DropdownButtonFormField<T>(
      key: ValueKey('$label|$selected|${values.length}'),
      initialValue: values.contains(selected) ? selected : null,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
      items: [
        for (final v in values)
          DropdownMenuItem<T>(value: v, child: Text(text(v))),
      ],
      onChanged: (v) {
        if (v != null) setState(() => onSelected(v));
      },
    );
  }

  String _programLabel(String name) {
    if (name.isEmpty) return 'All programs';
    for (final p in ProgramType.values) {
      if (p.name == name) return kTrackDefinitions[p]?.label ?? name;
    }
    return name;
  }

  ProgramType? get _track {
    for (final p in ProgramType.values) {
      if (p.name == _programType) return p;
    }
    return null;
  }

  /// Years the chosen program has; all four options when no program is set.
  List<int> get _yearChoices {
    final def = kTrackDefinitions[_track];
    if (def == null) return const [0, 1, 2, 3];
    return [0, ...(def.semestersPerYear.keys.toList()..sort())];
  }

  /// Semesters the chosen program has in the chosen year.
  List<int> get _semesterChoices {
    final def = kTrackDefinitions[_track];
    final count = def?.semestersPerYear[_yearNo];
    if (def == null || count == null) return const [0, 1, 2];
    return [0, for (var s = 1; s <= count; s++) s];
  }

  /// After the program or year changes, drop a year or semester it lacks.
  void _fixYearAndSemester() {
    if (!_yearChoices.contains(_yearNo)) _yearNo = 0;
    if (!_semesterChoices.contains(_semester)) _semester = 0;
  }
}
