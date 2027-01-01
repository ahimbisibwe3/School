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
}
