import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../providers/student_provider.dart';
import '../../../widgets/common/app_loading_indicator.dart';
import '../../../widgets/common/auth_scaffold.dart';
import 'student_claim_view.dart';
import 'student_sign_in_view.dart';
import 'student_start_widgets.dart';
import 'student_verify_email_view.dart';
import 'student_welcome_view.dart';

/// The one Student entry. The sign-in decides which step shows: sign in,
/// verify email, Welcome or the activation-code form. The router
/// moves a student on to the dashboard once everything is done.
class StudentStartScreen extends StatelessWidget {
  const StudentStartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final student = context.watch<StudentProvider>();

    if (student.isRestoring) {
      return const Scaffold(body: AppLoadingIndicator(message: 'Loading…'));
    }

    return switch (student.stage) {
      StudentStage.signedOut => const StudentSignInView(),
      StudentStage.checking ||
      StudentStage.active =>
        const Scaffold(body: AppLoadingIndicator(message: 'Loading your account…')),
      StudentStage.verifyEmail => const StudentVerifyEmailView(),
      StudentStage.welcome => const StudentWelcomeView(),
      StudentStage.claim => const StudentClaimView(),
      StudentStage.error => const _StudentErrorView(),
      StudentStage.blocked => const _StudentBlockedView(),
    };
  }
}

class _StudentErrorView extends StatelessWidget {
  const _StudentErrorView();

  @override
  Widget build(BuildContext context) {
    final student = context.watch<StudentProvider>();
    return AuthScaffold(
      title: 'CONFIGSCH Student Access',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            student.lastError?.message ?? 'Something went wrong. Try again.',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: student.retry,
            child: const Text('Try again'),
          ),
          const SizedBox(height: 8),
          const StudentSignOutButton(),
        ],
      ),
    );
  }
}

/// A terminated student, or that student's guardian: nothing opens.
class _StudentBlockedView extends StatelessWidget {
  const _StudentBlockedView();

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      title: 'CONFIGSCH Student Access',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Account blocked',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          const Text(
            'Contact administration.',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          const StudentSignOutButton(),
        ],
      ),
    );
  }
}
