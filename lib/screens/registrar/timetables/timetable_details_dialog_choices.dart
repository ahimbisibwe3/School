part of 'timetable_details_dialog.dart';

extension _DetailsChoices on _DetailsDialogState {
  List<Widget> _choices() {
    return [
      _dropdown<TimetableType>(
        label: 'Type',
        values: TimetableType.values,
        selected: _type,
        text: (t) => t.label,
        onSelected: (t) => _type = t,
      ),
      const SizedBox(height: 16),
      _dropdown<TimetableAudience>(
        label: 'Who is it for?',
        values: TimetableAudience.values,
        selected: _audience,
        text: (a) => a.label,
        onSelected: (a) => _audience = a,
      ),
      const SizedBox(height: 16),
      _dropdown<String>(
        label: 'Program',
        values: ['', ...ProgramType.values.map((p) => p.name)],
        selected: _programType,
        text: _programLabel,
        onSelected: (name) {
          _programType = name;
          _fixYearAndSemester();
        },
      ),
      const SizedBox(height: 16),
      _dropdown<int>(
        label: 'Year',
        values: _yearChoices,
        selected: _yearNo,
        text: (y) => y == 0 ? 'All years' : 'Year $y',
        onSelected: (y) {
          _yearNo = y;
          _fixYearAndSemester();
        },
      ),
      const SizedBox(height: 16),
      _dropdown<int>(
        label: 'Semester',
        values: _semesterChoices,
        selected: _semester,
        text: (s) => s == 0 ? 'All semesters' : 'Semester $s',
        onSelected: (s) => _semester = s,
      ),
    ];
  }
}
