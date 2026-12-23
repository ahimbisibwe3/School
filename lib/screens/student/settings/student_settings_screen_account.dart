part of 'student_settings_screen.dart';

extension _SettingsAccount on StudentSettingsScreen {
  List<Widget> _accountSection(
    BuildContext context,
    StudentRecord student,
    String trackLabel,
  ) {
    return [
      // Student identity
      SettingsSectionLabel(text: 'Account'),
      const SizedBox(height: 8),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(student.name, style: AppTypography.heading3(context)),
              const SizedBox(height: 4),
              Text(trackLabel, style: AppTypography.bodyMuted(context)),
              Text(
                'Year ${student.year} · Semester ${student.semester}',
                style: AppTypography.caption(context),
              ),
              const Divider(height: 24),
              SettingsInfoRow(label: 'Admission number', value: student.admissionNumber),
              if ((student.htin ?? '').isNotEmpty)
                SettingsInfoRow(label: 'HTIN (from UHPAB)', value: student.htin!),
              SettingsInfoRow(
                label: 'Status',
                value: student.status.label,
                valueColor: student.isActive ? AppColors.success : AppColors.error,
              ),
            ],
          ),
        ),
      ),
    ];
  }
}
