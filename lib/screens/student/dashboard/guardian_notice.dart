import 'package:material_ui/material_ui.dart';
import '../../../widgets/common/app_icon.dart';

/// Shown at the top of a parent or guardian's view, so it feels like a
/// parent looking at their child's school data, not the student's own page.
class GuardianNotice extends StatelessWidget {
  final String studentName;
  const GuardianNotice({super.key, required this.studentName});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      color: scheme.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppIcon(AppIcons.shield, color: scheme.onSecondaryContainer),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'You are viewing ${studentName.isEmpty ? 'your student' : '$studentName\u2019s'} '
                'school records as a parent or guardian. Sign in only on a '
                'device you trust, and sign out of every session when you '
                'are done.',
                style: TextStyle(color: scheme.onSecondaryContainer),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
