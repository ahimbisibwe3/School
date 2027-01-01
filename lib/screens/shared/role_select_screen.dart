import 'package:material_ui/material_ui.dart';
import '../../widgets/common/app_icon.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import '../../core/router/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../widgets/common/centered_page_content.dart';

part 'role_select_screen_role_button.dart';

/// Staff, Student and public entry. Tutors sign in under Staff.
class RoleSelectScreen extends StatelessWidget {
  const RoleSelectScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primary,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle.light,
      ),
      body: SafeArea(
        child: CenteredPageContent(
          maxWidth: 560,
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 64,
                height: 64,
                child: Image.asset(
                  'assets/icons/app_icon.png',
                  fit: BoxFit.contain,
                  semanticLabel: 'configsch logo',
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'Continue as',
                textAlign: TextAlign.center,
                style: AppTypography.heading2(context).copyWith(color: Colors.white),
              ),
              const SizedBox(height: 40),
              _RoleButton(
                label: 'Staff',
                icon: Icons.admin_panel_settings,
                // push, so back returns here.
                onTap: () => context.push(AppRoutes.staffLogin),
              ),
              const SizedBox(height: 16),
              _RoleButton(
                label: 'Student',
                icon: Icons.person,
                onTap: () => context.push(AppRoutes.studentStart),
              ),
              const SizedBox(height: 28),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Colors.white, width: 1.5),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  onPressed: () => context.push(AppRoutes.publicHome),
                  icon: const AppIcon(AppIcons.globeShowingEuropeAfrica),
                  label: Text(
                    'Public',
                    style: AppTypography.button(context).copyWith(
                      fontSize: 16,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Colors.white, width: 1.5),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  onPressed: () => context.push(AppRoutes.publicApply),
                  icon: const AppIcon(AppIcons.graduationCap),
                  label: Text(
                    'Admission',
                    style: AppTypography.button(context).copyWith(
                      fontSize: 16,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

