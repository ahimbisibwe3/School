import 'dart:io' show Platform;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../../../widgets/common/app_icon.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/utils/admission_number.dart';
import '../../../data/models/office_alert.dart';
import '../../../data/models/student_contact.dart';
import '../../../data/models/student_interview.dart';
import '../../../data/repositories/student_contact_repository.dart';
import '../../../data/repositories/student_interview_repository.dart';
import '../../../data/services/student_account_api.dart';
import '../../../widgets/common/action_stack.dart';

part 'student_account_section_run.dart';
part 'student_account_section_login.dart';
part 'student_account_section_code_dialog.dart';
part 'student_account_section_code_dialog_activation_code_dialog.dart';
part 'student_account_section_code_dialog_load_score.dart';
part 'student_account_section_login_more.dart';

/// The Registrar's and Principal level's controls for a student's sign-in:
/// issue the one-time student link (the message with the interview result and
/// the link to the admission form, which carries the activation code), reset the
/// account (new code), block it, make the sign-in email follow the email on
/// the student's record.
class StudentAccountSection extends StatelessWidget {
  final String admissionNumber;

  /// The Registrar or the Principal level. A Registrar assistant sends a
  /// first link only: no reset or block.
  final bool senior;
  const StudentAccountSection({
    super.key,
    required this.admissionNumber,
    this.senior = true,
  });

  /// After the interview is recorded: issues the activation code and opens the
  /// message that gives the student the result, thanks them and carries the
  /// link to activate the account.
  Future<void> sendInterviewResult(BuildContext context, num score) =>
      _issueCode(context, interviewScore: score);

  @override
  Widget build(BuildContext context) => ActionStack(
    children: [
      FilledButton.icon(
        onPressed: () => _issueCode(context),
        icon: const AppIcon(AppIcons.key),
        label: const Text('Student link'),
      ),
      if (senior) ...[
        OutlinedButton.icon(
          onPressed: () => _block(context),
          icon: const AppIcon(AppIcons.prohibited),
          label: const Text('Block account'),
        ),
      ],
    ],
  );
}
