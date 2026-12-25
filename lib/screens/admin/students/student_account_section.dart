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
import '../../../data/repositories/student_contact_repository.dart';
import '../../../data/services/student_account_api.dart';

part 'student_account_section_run.dart';
part 'student_account_section_login.dart';
part 'student_account_section_code_dialog.dart';

/// The Registrar's and Principal level's controls for a student's sign-in:
/// issue the one-time activation code for the admission form, reset the
/// account (new code), block it, make the sign-in email follow the email on
/// the student's record, or move it to another admission number.
class StudentAccountSection extends StatelessWidget {
  final String admissionNumber;
  const StudentAccountSection({super.key, required this.admissionNumber});

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    children: [
      FilledButton.icon(
        onPressed: () => _issueCode(context),
        icon: const AppIcon(AppIcons.key),
        label: const Text('Activation code'),
      ),
      OutlinedButton.icon(
        onPressed: () => _block(context),
        icon: const AppIcon(AppIcons.prohibited),
        label: const Text('Block account'),
      ),
      OutlinedButton.icon(
        onPressed: () => _move(context),
        icon: const Icon(Icons.swap_horiz),
        label: const Text('Move to another number'),
      ),
    ],
  );
}
