part of 'student_account_inactive_screen.dart';

extension _InactiveBody on StudentAccountInactiveScreen {
  Widget _body(BuildContext context, String title, String message) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.block,
                size: 56,
                color: Colors.grey.shade600,
              ),
              const SizedBox(height: 16),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 24),
              OutlinedButton.icon(
                icon: const Icon(Icons.exit_to_app, size: 18),
                label: const Text('Sign out'),
                onPressed: () async {
                  await context.read<StudentProvider>().clearSession();
                  if (context.mounted) {
                    context.go(AppRoutes.studentStart);
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
