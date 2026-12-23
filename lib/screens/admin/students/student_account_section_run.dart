part of 'student_account_section.dart';

extension StudentAccountSectionRun on StudentAccountSection {
  Future<void> _run(
    BuildContext context,
    String done,
    Future<void> Function(StudentAccountApi api) action,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final api = StudentAccountApi();
    var message = done;
    try {
      await action(api);
    } on AppFailure catch (e) {
      message = e.message;
    } finally {
      api.close();
    }
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _move(BuildContext context) async {
    final controller = TextEditingController();
    final number = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Move account to another number'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'New admission number'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(controller.text),
            child: const Text('Move'),
          ),
        ],
      ),
    );
    if (number == null || number.trim().isEmpty || !context.mounted) return;
    await _run(
      context,
      'Account moved.',
      (api) => api.relink(admissionNumber, number.trim()),
    );
  }
}
