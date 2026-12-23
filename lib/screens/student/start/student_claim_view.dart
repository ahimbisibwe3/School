import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/utils/admission_number.dart';
import '../../../providers/student_provider.dart';
import '../../../widgets/common/auth_scaffold.dart';
import '../../../widgets/forms/app_text_field.dart';
import 'student_start_widgets.dart';

part 'student_claim_view_submit.dart';

/// Admission number, full names and the one-time activation code from the
/// admission form. If all three match the account is linked. A mismatch gives
/// one message that never says which part was wrong.
class StudentClaimView extends StatefulWidget {
  const StudentClaimView({super.key});

  @override
  State<StudentClaimView> createState() => _StudentClaimViewState();
}

class _StudentClaimViewState extends State<StudentClaimView> {
  final _formKey = GlobalKey<FormState>();
  final _number = TextEditingController();
  final _names = TextEditingController();
  final _code = TextEditingController();

  @override
  void dispose() {
    _number.dispose();
    _names.dispose();
    _code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final student = context.watch<StudentProvider>();

    return AuthScaffold(
      title: 'CONFIGSCH Student Access',
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const StartHeading('Your student details'),
            const SizedBox(height: 8),
            const Text(
              'Enter your admission number, your full names and the activation '
              'code on your admission form.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            AppTextField(
              controller: _number,
              label: 'Admission number',
              validator: (v) => AdmissionNumber.basicError(v ?? ''),
            ),
            const SizedBox(height: 16),
            AppTextField(
              controller: _names,
              label: 'Full names',
              validator: (v) =>
                  (v == null || v.trim().split(RegExp(r'\s+')).length < 2)
                  ? 'Enter your full names'
                  : null,
            ),
            const SizedBox(height: 16),
            AppTextField(
              controller: _code,
              label: 'Activation code',
              validator: (v) =>
                  (v == null || v.trim().length < 8) ? 'Enter the code' : null,
            ),
            if (student.lastError != null) StartError(student.lastError!),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: student.isBusy ? null : _submit,
              child: const Text('Link my account'),
            ),
            TextButton(
              onPressed: student.isBusy ? null : student.cancelClaim,
              child: const Text('Back'),
            ),
          ],
        ),
      ),
    );
  }
}
