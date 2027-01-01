import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../core/router/app_routes.dart';
import '../../../providers/auth_provider.dart';
import '../../../data/models/tutor_account.dart';

/// Shown to a tutor who is awaiting approval, suspended or terminated.
class TutorAccountInactiveScreen extends StatelessWidget {
  const TutorAccountInactiveScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final tutor = context.watch<AuthProvider>().tutorAccount;
    final isTerminated = tutor?.status == AccountStatus.terminated;
    final isPending = tutor?.isPending ?? false;

    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isPending ? Icons.hourglass_top : Icons.block,
                size: 56,
                color: Colors.grey.shade600,
              ),
              const SizedBox(height: 16),
              Text(
                isPending
                    ? 'Awaiting Approval'
                    : isTerminated
                        ? 'Account Terminated'
                        : 'Account Suspended',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                isPending
                    ? 'Your registration is waiting for approval by the '
                        'Principal or Deputy. This page opens once you are '
                        'approved.'
                    : isTerminated
                        ? 'Your tutor account has been terminated. Contact '
                            'the Registrar if you believe this is a mistake.'
                        : 'Your tutor account has been suspended. Contact '
                            'the Registrar for details.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 24),
              OutlinedButton(
                onPressed: () async {
                  await context.read<AuthProvider>().signOut();
                  if (context.mounted) context.go(AppRoutes.roleSelect);
                },
                child: const Text('Sign Out'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
