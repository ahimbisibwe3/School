import '../../core/errors/app_failure.dart';
import '../../core/utils/student_name_check.dart';
import 'student_account_api.dart';

/// Null when [text] names no student; else why it cannot go to the public.
/// For the Nurse's posts and edits: the Worker checks the text against the
/// students and answers with the names it found, so she never gets the list.
/// If the check cannot run the post waits, never passes unchecked.
Future<String?> studentNamedBy(String text) async {
  if (mentionsAdmissionNumber(text)) {
    return 'A public post cannot carry an admission number. Take it out.';
  }
  final api = StudentAccountApi();
  try {
    final named = await api.namedStudents(text);
    if (named.isEmpty) return null;
    return 'This post names ${named.join(', ')}. Health posts to the public '
        'must not name a student. Take the name out, or send a notice to '
        'that student alone.';
  } on AppFailure {
    return 'Could not check the post for student names. Try again.';
  } finally {
    api.close();
  }
}
