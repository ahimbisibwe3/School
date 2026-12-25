import 'package:material_ui/material_ui.dart';
import '../../../widgets/common/app_icon.dart';
import '../../../core/constants/academic_structure.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../data/models/subject.dart';

/// Subject row.
class SubjectTile extends StatelessWidget {
  final Subject subject;
  final VoidCallback onTap;

  const SubjectTile({super.key, required this.subject, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final trackLabel = kTrackDefinitions[subject.programType]?.label ??
        subject.programType.name;

    return ListTile(
      leading: const AppIcon(AppIcons.openBook, color: AppColors.primary),
      title: Text(subject.name, style: AppTypography.body(context)),
      subtitle: Text(
        '$trackLabel · Year ${subject.year}, Sem ${subject.semester}',
        style: AppTypography.caption(context),
      ),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }
}
