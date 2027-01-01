import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../../core/errors/app_failure.dart';
import '../../../providers/auth_provider.dart';
import '../../../widgets/common/auth_scaffold.dart';

part 'staff_awaiting_screen_say.dart';
part 'staff_awaiting_screen_resend.dart';

/// Shown to someone whose application has not been approved, tutors included.
/// Opens the app by itself once they are approved (the auth provider watches
/// the record).
class StaffAwaitingScreen extends StatefulWidget {
  const StaffAwaitingScreen({super.key});

  @override
  State<StaffAwaitingScreen> createState() => _StaffAwaitingScreenState();
}

class _StaffAwaitingScreenState extends State<StaffAwaitingScreen> {
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final application = auth.application;
    // A tutor has no application: the tutor record itself is waiting.
    final tutor = auth.isPendingTutor ? auth.tutorAccount : null;
    final rejected = application?.isRejected ?? false;
    final verified = application?.verified ?? false;

    return AuthScaffold(
      title: rejected ? 'Application not approved' : 'Awaiting approval',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (application != null)
            Text(
              '${application.name}, applying as ${application.position}.',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            )
          else if (tutor != null)
            Text(
              '${tutor.name}, applying as Tutor.',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
          const SizedBox(height: 12),
          if (rejected) ...[
            const Text('The Principal or Deputy Principal did not approve '
                'this application.'),
            if ((application?.rejectionReason ?? '').isNotEmpty) ...[
              const SizedBox(height: 8),
              Text('Reason: ${application!.rejectionReason}'),
            ],
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _busy ? null : _reapply,
              child: const Text('Correct and apply again'),
            ),
          ] else ...[
            const Text('The Principal or Deputy will review your '
                'application. This screen opens the app once approved.'),
            const SizedBox(height: 16),
            if (application != null && !verified) ...[
              const Text('First, confirm your email with the link we sent to '
                  'you, then tap the button below.'),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: _busy ? null : _check,
                child: const Text('I have confirmed my email'),
              ),
              TextButton(
                onPressed: _busy ? null : _resend,
                child: const Text('Send the link again'),
              ),
            ] else if (application != null)
              const Text('Your email is confirmed.'),
          ],
          const SizedBox(height: 24),
          OutlinedButton(
            onPressed: _busy ? null : () => auth.signOut(),
            child: const Text('Sign out'),
          ),
        ],
      ),
    );
  }
}
