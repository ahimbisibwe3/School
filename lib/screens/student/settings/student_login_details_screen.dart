import 'package:material_ui/material_ui.dart';
import '../../../widgets/common/app_icon.dart';
import 'package:provider/provider.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/utils/fee_slip_pdf.dart';
import '../../../core/utils/save_file.dart';
import '../../../data/services/student_account_api.dart';
import '../../../providers/student_provider.dart';
import '../../../widgets/common/app_error_display.dart';
import '../../../widgets/common/action_stack.dart';

part 'student_login_details_screen_actions.dart';

/// The student's login details: admission number, username and emails, as a
/// page to read or save as a PDF. It never shows a password or an activation
/// code. The email the Registrar holds is shown automatically and only the
/// Registrar changes it; the student may add one more.
class StudentLoginDetailsScreen extends StatefulWidget {
  const StudentLoginDetailsScreen({super.key});

  @override
  State<StudentLoginDetailsScreen> createState() =>
      _StudentLoginDetailsScreenState();
}

class _StudentLoginDetailsScreenState extends State<StudentLoginDetailsScreen> {
  final _api = StudentAccountApi();
  StudentLoginDetails? _details;
  AppFailure? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _api.close();
    super.dispose();
  }

  Widget _row(String label, String value) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.bodySmall),
        Text(
          value.isEmpty ? 'None' : value,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final student = context.watch<StudentProvider>().currentStudent;
    final d = _details;
    return Scaffold(
      appBar: AppBar(title: const Text('Login details')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          if (_error != null) AppInlineError(failure: _error!),
          if (student != null) ...[
            _row('Name', student.name),
            _row('Admission number', student.admissionNumber),
          ],
          if (d == null && _error == null)
            const Center(child: CircularProgressIndicator()),
          if (d != null) ...[
            _row('Username', d.username),
            _row('Email on file with the Registrar', d.registrarEmail),
            const Text(
              'Only the Registrar can change this email. Ask the Registrar if '
              'it is wrong or no longer works.',
            ),
            const SizedBox(height: 12),
            _row('Another sign-in email', d.aliasEmail),
            ActionStack(
              children: [
                OutlinedButton(
                  onPressed: _busy ? null : _addEmail,
                  child: Text(d.aliasEmail.isEmpty ? 'Add an email' : 'Change'),
                ),
                if (d.aliasEmail.isNotEmpty)
                  TextButton(
                    onPressed: _busy ? null : _removeEmail,
                    child: const Text('Remove'),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            _row('Phone on file', d.phone),
            const Text(
              'Sign in with your admission number, username or email and your '
              'password.',
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: student == null ? null : _savePdf,
              icon: const AppIcon(AppIcons.pageFacingUp),
              label: const Text('Save as PDF'),
            ),
          ],
        ],
      ),
    );
  }
}
