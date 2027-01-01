import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../../core/errors/app_failure.dart';
import 'package:go_router/go_router.dart';
import '../../../core/router/app_routes.dart';
import '../../../providers/auth_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../widgets/common/auth_scaffold.dart';
import '../../../widgets/common/biometric_sign_in_button.dart';
import '../../../widgets/common/google_sign_in_button.dart';
import '../../../widgets/forms/app_text_field.dart';

part 'staff_login_screen_submit.dart';

/// The one staff entry: email and password, Google, or create an account. The
/// account decides the screen, so no position is picked and no role shows.
/// Watches AuthProvider, since errors arrive after signIn() returns.
class StaffLoginScreen extends StatefulWidget {
  const StaffLoginScreen({super.key});

  @override
  State<StaffLoginScreen> createState() => _StaffLoginScreenState();
}

class _StaffLoginScreenState extends State<StaffLoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _isSubmitting = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    // Shows sign-in and role errors alike.
    final error = auth.lastError;
    final isBusy = _isSubmitting || auth.isResolving;

    return AuthScaffold(
      title: 'Staff Login',
      child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppTextField(
                controller: _emailController,
                label: 'Email',
                keyboardType: TextInputType.emailAddress,
                validator: (v) => (v == null || !v.contains('@'))
                    ? 'Enter a valid email'
                    : null,
              ),
              const SizedBox(height: 16),
              AppTextField(
                controller: _passwordController,
                label: 'Password',
                obscureText: true,
                error: error,
                validator: (v) =>
                    (v == null || v.isEmpty) ? 'Required' : null,
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: isBusy ? null : _forgotPassword,
                  child: const Text('Forgot password?'),
                ),
              ),
              const SizedBox(height: 8),
              ElevatedButton(
                onPressed: isBusy ? null : _submit,
                child: isBusy
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.primary,
                        ),
                      )
                    : const Text('Log In'),
              ),
              const BiometricSignInButton(door: LoginDoor.staff),
              GoogleSignInButton(onPressed: isBusy ? null : _submitGoogle),
              const SizedBox(height: 8),
              TextButton(
                onPressed: isBusy
                    ? null
                    : () {
                        context.read<AuthProvider>().clearError();
                        context.push(AppRoutes.staffRegister);
                      },
                child: const Text('Create account'),
              ),
            ],
          ),
        ),
    );
  }
}
