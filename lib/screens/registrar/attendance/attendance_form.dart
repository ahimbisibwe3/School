// ignore_for_file: invalid_use_of_protected_member

part of 'attendance_screen.dart';

extension _AttendanceForm on _AttendanceScreenState {
  Widget _buildHeader() {
    return Column(
      key: const ValueKey('header'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!_canEdit)
          const Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: Text(
              'View only. The Registrar and Deputy Registrars make changes here.',
            ),
          ),
        if (widget.unit != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.unit!.name,
                    style: Theme.of(context).textTheme.titleMedium),
                Text(
                  '${courseOf(widget.unit!.programType)} · '
                  'Year ${widget.unit!.year} Semester ${widget.unit!.semester}',
                ),
              ],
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
