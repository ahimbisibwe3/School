// ignore_for_file: invalid_use_of_protected_member
part of 'academic_structure_picker.dart';

extension _AcademicStructurePickerStateAvailableYears on _AcademicStructurePickerState {
  List<int> get _availableYears {
    final track = _track;
    if (track == null) return [];
    return kTrackDefinitions[track]!.semestersPerYear.keys.toList()..sort();
  }

  List<int> get _availableSemesters {
    final track = _track;
    final year = _year;
    if (track == null || year == null) return [];
    final count = kTrackDefinitions[track]!.semestersPerYear[year];
    if (count == null) return [];
    return List.generate(count, (i) => i + 1);
  }

  void _onTrackChanged(ProgramType? track) {
    setState(() {
      _track = track;
      // New track: reset year and semester.
      _year = null;
      _semester = null;
    });
    widget.onChanged(_track, _year, _semester);
  }

  void _onYearChanged(int? year) {
    setState(() {
      _year = year;
      _semester = null;
    });
    widget.onChanged(_track, _year, _semester);
  }

  void _onSemesterChanged(int? semester) {
    setState(() => _semester = semester);
    widget.onChanged(_track, _year, _semester);
  }
}
