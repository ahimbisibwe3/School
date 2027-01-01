part of 'result_access_screen.dart';

extension _ResultAccessScreenStateSet on _ResultAccessScreenState {
  Future<void> _set(StudentRecord student, bool allowed) async {
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(allowed ? 'Allow viewing?' : 'Stop allowing?'),
        content: Text(
          allowed
              ? '${student.name} will see published UHPAB results despite the '
                  'fees, until you turn this off.'
              : 'Unpaid fees will hide the UHPAB results of ${student.name} '
                  'again.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await _repository.setAllowed(student.admissionNumber, allowed);
    } on AppFailure catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  /// Shows [build] once the stream has data.
  Widget _when<T>(Stream<T> stream, Widget Function(T) build) =>
      StreamBuilder<T>(
        stream: stream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const AppErrorDisplay(
              failure: FeeFailure(
                'Could not load. Check your connection and permissions.',
              ),
            );
          }
          final data = snapshot.data;
          return data == null ? const AppLoadingIndicator() : build(data);
        },
      );
}
