import 'package:material_ui/material_ui.dart';
import '../../data/services/auth_service.dart';

/// "or" divider and Continue with Google. Draws nothing where Google sign-in
/// isn't supported (Windows).
class GoogleSignInButton extends StatelessWidget {
  final VoidCallback? onPressed;

  const GoogleSignInButton({super.key, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    if (!AuthService.googleSupported) return const SizedBox.shrink();
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 16),
        Row(
          children: const [
            Expanded(child: Divider()),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 12),
              child: Text('or'),
            ),
            Expanded(child: Divider()),
          ],
        ),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: onPressed,
          icon: const Icon(Icons.account_circle_outlined),
          label: const Text('Continue with Google'),
        ),
      ],
    );
  }
}
