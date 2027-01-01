import 'package:material_ui/material_ui.dart';
import '../../../widgets/common/app_icon.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/academic_structure.dart';
import '../../../core/router/app_routes.dart';
import '../../../data/models/subject.dart';
import '../../../data/models/tutor_assignment.dart';
import '../../classwork/subject_classwork_screen.dart';
import '../coursework/tutor_coursework_screen.dart';

/// One assigned subject. The list loads every subject together, so a row
/// never reads on its own.
class AssignedSubjectTile extends StatelessWidget {
  final TutorAssignment assignment;

  /// Null once loaded means the subject no longer exists.
  final Subject? subject;
  final bool loading;

  const AssignedSubjectTile({super.key, 
    required this.assignment,
    required this.subject,
    this.loading = false,
  });

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const ListTile(
        title: Text('Loading...'),
        leading: AppIcon(AppIcons.openBook),
      );
    }
    final subject = this.subject;
    if (subject == null) {
      // Subject deleted after assignment.
      return const ListTile(
        title: Text('Subject no longer exists'),
        leading: Icon(Icons.error_outline, color: Colors.orange),
      );
    }

    final trackLabel = kTrackDefinitions[subject.programType]?.label ??
        subject.programType.name;

    return ListTile(
          leading: const AppIcon(AppIcons.openBook),
          title: Text(subject.name),
          subtitle: Text(
            '$trackLabel · Year ${subject.year}, Sem ${subject.semester}'
            '${assignment.coversWholeSubject ? '' : '\nTopics: ${assignment.topics.join(', ')}'}',
          ),
          isThreeLine: !assignment.coversWholeSubject,
          onTap: () =>
              context.push(AppRoutes.tutorSubject, extra: subject),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: const AppIcon(AppIcons.clipboard),
                tooltip: 'Classwork',
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => SubjectClassworkScreen(
                      subjectId: subject.id,
                      subjectName: subject.name,
                    ),
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.edit_note),
                tooltip: 'Coursework marks',
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const TutorCourseworkScreen(),
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.upload_file),
                tooltip: 'Upload content',
                onPressed: () =>
                    context.push(AppRoutes.tutorUpload, extra: subject),
              ),
              IconButton(
                icon: const Icon(Icons.archive_outlined),
                tooltip: 'Archive',
                onPressed: () =>
                    context.push(AppRoutes.tutorArchive, extra: subject),
              ),
            ],
          ),
    );
  }
}
