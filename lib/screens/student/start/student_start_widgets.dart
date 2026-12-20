import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/theme/app_typography.dart';
import '../../../providers/student_provider.dart';
import '../../../widgets/common/app_error_display.dart';

/// The heading used on every student sign-in step.
class StartHeading extends StatelessWidget {
  final String text;
  const StartHeading(this.text, {super.key});

  @override
  Widget build(BuildContext context) => Text(
        text,
        textAlign: TextAlign.center,
        style: AppTypography.heading3(context).copyWith(color: Colors.white),
      );
}

/// An error under a form, in the sign-in look.
class StartError extends StatelessWidget {
  final AppFailure failure;
  const StartError(this.failure, {super.key});

  @override
  Widget build(BuildContext context) => AppInlineError(failure: failure);
}

/// Sign out of the account (a different Google account, or a borrowed phone).
class StudentSignOutButton extends StatelessWidget {
  const StudentSignOutButton({super.key});

  @override
  Widget build(BuildContext context) => TextButton(
        onPressed: context.watch<StudentProvider>().isBusy
            ? null
            : () => context.read<StudentProvider>().clearSession(),
        child: const Text('Sign out'),
      );
}
