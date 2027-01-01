import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../providers/student_provider.dart';
import '../../../widgets/common/auth_scaffold.dart';
import 'student_start_widgets.dart';

/// Signed in, no admission number yet. Students get their number from the
/// Registrar; until it is linked nothing else is open.
class StudentWelcomeView extends StatelessWidget {
  const StudentWelcomeView({super.key});

  @override
  Widget build(BuildContext context) {
    final student = context.watch<StudentProvider>();
    return AuthScaffold(
      title: 'CONFIGSCH Student Access',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const StartHeading('Welcome to configsch'),
          const SizedBox(height: 8),
          const Text(
            'To use your student account, link it with the activation code '
            'on your admission form.',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: student.startClaim,
            child: const Text('Link with my activation code'),
          ),
          const StudentSignOutButton(),
        ],
      ),
    );
  }
}
