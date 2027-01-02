import 'package:material_ui/material_ui.dart';
import '../../../widgets/common/app_icon.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/academic_structure.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/admission_number.dart';
import '../../../providers/student_provider.dart';
import '../../../widgets/common/app_error_display.dart';
import '../../../widgets/common/privacy_tile.dart';
import '../../../widgets/device/biometric_tile.dart';
import '../../../widgets/device/reminder_settings_tile.dart';
import 'settings_section_label.dart';
import 'student_login_details_screen.dart';
import 'username_button.dart';
import 'settings_info_row.dart';
import 'student_delete_account_card.dart';
import 'student_photo_card.dart';
import '../../../data/models/student_record.dart';

part 'student_settings_screen_change_pin.dart';
part 'student_settings_screen_account.dart';
part 'student_settings_screen_sections.dart';

/// The student's details, username, and sign out (confirmed first), for
/// borrowed phones.
class StudentSettingsScreen extends StatelessWidget {
  const StudentSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<StudentProvider>();
    final student = provider.currentStudent;
    // A parent or guardian only reads: no photo change, no username.
    final readOnly = provider.isGuardian;

    if (student == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Settings')),
        body: const AppErrorDisplay(
          failure: UnknownFailure('No active student session.'),
        ),
      );
    }

    final trackLabel =
        kTrackDefinitions[student.programType]?.label ??
        student.programType.name;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          if (readOnly)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'You are viewing this student\u2019s records as a parent or '
                  'guardian. You can read everything but change nothing.',
                ),
              ),
            )
          else
            StudentPhotoCard(
              admissionKey: AdmissionNumber.bioKey(student.admissionNumber),
              name: student.name,
            ),
          const SizedBox(height: 16),

          ..._accountSection(context, student, trackLabel),
          // A parent's phone gets the reminders too.
          const SizedBox(height: 8),
          const Card(child: ReminderSettingsTile()),
          if (!readOnly) ...[
            const SizedBox(height: 8),
            const Card(child: BiometricTile()),
          ],

          const SizedBox(height: 32),

          if (!readOnly) ...[
            ..._securitySection(context),
            const SizedBox(height: 32),
            const StudentDeleteAccountCard(),
            const SizedBox(height: 32),
          ],

          const Card(child: PrivacyTile()),
          const SizedBox(height: 16),
          ..._sessionSection(context),
        ],
      ),
    );
  }
}
