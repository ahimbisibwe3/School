// ignore_for_file: invalid_use_of_protected_member

part of 'coursework_screen.dart';

extension _CourseworkForm on _CourseworkScreenState {
  Widget _buildHeader() {
    return Column(
      key: const ValueKey('header'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!_canEdit)
          const Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: Text(
              'View only. The Registrar and assistants make changes here.',
            ),
          ),
        if (widget.subject case final subject?)
          Text(subject.name, style: Theme.of(context).textTheme.titleMedium)
        else
        // Locked while marks are unsaved; dimmed so the list doesn't jump.
        IgnorePointer(
          ignoring: _dirty || _busy,
          child: Opacity(
            opacity: _dirty ? 0.5 : 1,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AcademicStructurePicker(
                  key: ValueKey(_pickerGen),
                  initialTrack: _track,
                  initialYear: _year,
                  initialSemester: _semester,
                  onChanged: (track, year, semester) => setState(() {
                    if (track != _track) {
                      _subjects = track == null
                          ? null
                          : StructureRepository()
                              .watchSubjectsForTrack(track)
                              .first;
                    }
                    _track = track;
                    _year = year;
                    _semester = semester;
                    _subject = null;
                    _clearRows();
                  }),
                ),
                const SizedBox(height: 12),
                if (_year != null && _semester != null) _buildSubjectPicker(),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (_error != null) ...[
          AppInlineError(failure: _error!),
          OutlinedButton(
            onPressed: () => _loadClass(_subject!),
            child: const Text('Try again'),
          ),
        ] else if (_subject != null && _rows == null)
          const AppLoadingIndicator()
        else if (_rows?.isEmpty ?? false)
          const Text('No active students in this class.'),
      ],
    );
  }
}
