import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../data/services/student_account_api.dart';
import '../../../providers/auth_provider.dart';
import '../../../widgets/common/auth_scaffold.dart';
import '../../../widgets/common/biometric_sign_in_button.dart';
import '../../../widgets/common/google_sign_in_button.dart';
import '../../../widgets/forms/app_text_field.dart';
import 'student_activate_view.dart';

part 'student_sign_in_view_run.dart';
part 'student_sign_in_view_fields.dart';
part 'student_sign_in_view_buttons.dart';
part 'student_sign_in_view_run_more.dart';

/// Student sign-in: a username, email or admission number with the password,
/// or Google. A first-time student activates with the code on the admission
/// form. A parent or guardian turns on the switch and uses the student's own
/// details for a read-only view.
class StudentSignInView extends StatefulWidget {
  const StudentSignInView({super.key});

  @override
  State<StudentSignInView> createState() => _StudentSignInViewState();
}

class _StudentSignInViewState extends State<StudentSignInView> {
  final _formKey = GlobalKey<FormState>();
  final _identifier = TextEditingController();
  final _names = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;

  // A parent or guardian: the student's admission number, full names and
  // password give a read-only view.
  bool _guardian = false;

  @override
  void dispose() {
    _identifier.dispose();
    _names.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final isBusy = _busy || auth.isResolving;

    return AuthScaffold(
      title: 'CONFIGSCH Student Access',
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Student sign in',
              textAlign: TextAlign.center,
              style: AppTypography.heading3(context)
                  .copyWith(color: Colors.white),
            ),
            const SizedBox(height: 24),
            ..._fields(auth, isBusy),
            const SizedBox(height: 8),
            ..._buttons(context, isBusy),
          ],
        ),
      ),
    );
  }
}
