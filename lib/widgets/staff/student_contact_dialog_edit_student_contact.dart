part of 'student_contact_dialog.dart';

/// Loads what is on record for [sharedKey] (admission number key or payment
/// code), then opens the editor. Used by the Registrar and the Bursar, who
/// share these details; the other office is told about a change.
Future<void> editStudentContact(
  BuildContext context, {
  required String sharedKey,
  required String name,
  required Office office,
}) async {
  final repository = StudentContactRepository();
  final messenger = ScaffoldMessenger.of(context);
  StudentContact current;
  try {
    current = await repository.load(sharedKey);
  } on AppFailure catch (e) {
    messenger.showSnackBar(SnackBar(content: Text(e.message)));
    return;
  }
  if (!context.mounted) return;
  await showDialog<void>(
    context: context,
    builder: (_) => StudentContactDialog(
      repository: repository,
      sharedKey: sharedKey,
      name: name,
      office: office,
      initial: current,
    ),
  );
}
