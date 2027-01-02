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
              'View only. The Registrar and Deputy Registrars make changes here.',
            ),
          ),
        if (widget.subject case final subject?)
          Text(subject.name, style: Theme.of(context).textTheme.titleMedium),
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
