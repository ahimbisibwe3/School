import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/utils/admission_number.dart';
import '../../../data/services/student_account_api.dart';
import '../../../providers/auth_provider.dart';
import '../../../widgets/common/auth_scaffold.dart';
import '../../../widgets/forms/app_text_field.dart';
import 'student_start_widgets.dart';

/// First-time activation: admission number, full names, the one-time code from
/// the admission form, and a password (typed twice). The code works once and
/// lasts 24 hours; the Registrar can issue a new one.
class StudentActivateView extends StatefulWidget {
  const StudentActivateView({super.key});

  @override
  State<StudentActivateView> createState() => _StudentActivateViewState();
}

class _StudentActivateViewState extends State<StudentActivateView> {
  final _formKey = GlobalKey<FormState>();
  final _number = TextEditingController();
  final _names = TextEditingController();
  final _code = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _busy = false;
  AppFailure? _error;

  @override
  void dispose() {
    _number.dispose();
    _names.dispose();
    _code.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    final navigator = Navigator.of(context);
    final api = StudentAccountApi();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final email = await api.activate(
        admissionNumber: _number.text.trim(),
        fullNames: _names.text.trim(),
        code: _code.text.trim(),
        password: _password.text,
      );
      await auth.signIn(
        email: email,
        password: _password.text,
        door: LoginDoor.student,
      );
      navigator.pop();
    } on AppFailure catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      api.close();
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      title: 'CONFIGSCH Student Access',
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const StartHeading('Activate your account'),
            const SizedBox(height: 8),
            const Text(
              'Use the admission number and activation code on your admission '
              'form, then choose a password.',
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
            const SizedBox(height: 16),
            AppTextField(
              controller: _password,
              label: 'Choose a password',
              obscureText: true,
              validator: (v) => (v == null || v.length < 8)
                  ? 'Use at least 8 characters'
                  : null,
            ),
            const SizedBox(height: 16),
            AppTextField(
              controller: _confirm,
              label: 'Confirm password',
              obscureText: true,
              validator: (v) =>
                  v != _password.text ? 'The passwords do not match' : null,
            ),
            if (_error != null) StartError(_error!),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _busy ? null : _submit,
              child: _busy
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Activate'),
            ),
            TextButton(
              onPressed: _busy ? null : () => Navigator.of(context).pop(),
              child: const Text('Back'),
            ),
          ],
        ),
      ),
    );
  }
}
