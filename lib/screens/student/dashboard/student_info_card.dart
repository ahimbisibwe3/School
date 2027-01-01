import 'package:material_ui/material_ui.dart';
import '../../../core/constants/academic_structure.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../data/models/student_record.dart';

/// Student identity card (admission number truncated).
class StudentInfoCard extends StatelessWidget {
  final StudentRecord student;

  const StudentInfoCard({super.key, required this.student});

  @override
  Widget build(BuildContext context) {
    final trackLabel = kTrackDefinitions[student.programType]?.label ??
        student.programType.name;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      color: AppColors.primary.withAlpha(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            student.name,
            style: AppTypography.heading2(context),
          ),
          const SizedBox(height: 4),
          Text(
            trackLabel,
            style: AppTypography.bodyMuted(context),
          ),
          Text(
            'Year ${student.year} · Semester ${student.semester}',
            style: AppTypography.caption(context),
          ),
          const SizedBox(height: 8),
          Text(
            'Admission number: ${_maskNumber(student.admissionNumber)}',
            style: AppTypography.caption(context).copyWith(
              fontFamily: 'monospace',
              letterSpacing: 0.5,
            ),
          ),
          // The HTIN UHPAB gives after verification; absent until then.
          if ((student.htin ?? '').isNotEmpty)
            Text(
              'HTIN (from UHPAB): ${_maskNumber(student.htin!)}',
              style: AppTypography.caption(context).copyWith(
                fontFamily: 'monospace',
                letterSpacing: 0.5,
              ),
            ),
        ],
      ),
    );
  }

  /// Hides the last three characters of the admission number on the dashboard.
  static String _maskNumber(String number) => number.length <= 3
      ? '•••'
      : '${number.substring(0, number.length - 3)}•••';
}
