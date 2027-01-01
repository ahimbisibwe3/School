import 'package:material_ui/material_ui.dart';
import '../../core/errors/app_failure.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';

/// Shows a typed [AppFailure].
class AppErrorDisplay extends StatelessWidget {
  final AppFailure failure;
  final VoidCallback? onRetry;

  const AppErrorDisplay({
    super.key,
    required this.failure,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 40, color: AppColors.error),
            const SizedBox(height: 12),
            Text(
              failure.message,
              textAlign: TextAlign.center,
              style: AppTypography.body(context),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 16),
              OutlinedButton(
                onPressed: onRetry,
                child: const Text('Try Again'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Inline variant for forms.
class AppInlineError extends StatelessWidget {
  final AppFailure failure;

  const AppInlineError({super.key, required this.failure});

  @override
  Widget build(BuildContext context) {
    // The theme's error colour, so it stays readable on the sign-in screens.
    final color = Theme.of(context).colorScheme.error;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        children: [
          Icon(Icons.error_outline, size: 16, color: color),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              failure.message,
              style: AppTypography.caption(context).copyWith(color: color),
            ),
          ),
        ],
      ),
    );
  }
}
