import 'package:material_ui/material_ui.dart';
import '../../../widgets/common/app_icon.dart';
import 'package:go_router/go_router.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/academic_structure.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/admission_number.dart';
import '../../../providers/student_provider.dart';
import '../../questions/my_questions_screen.dart';
import '../../../data/models/content_item.dart';
import '../../../data/models/subject.dart';
import '../../../data/services/storage_service.dart';
import '../../../providers/content_provider.dart';
import '../../../widgets/common/app_empty_state.dart';
import '../../../widgets/common/app_error_display.dart';
import '../../../widgets/common/app_loading_indicator.dart';
import 'content_item_tile.dart';
import '../../../widgets/content/content_type_filter_chips.dart';
import '../../../widgets/content/topic_filter_chips.dart';
import '../../../widgets/content/subject_progress_card.dart';

part 'student_subject_actions.dart';
part 'student_subject_screen_open_questions.dart';
part 'student_subject_screen_content_list.dart';
part 'student_subject_screen_filters.dart';

/// Read-only subject files for students.
class StudentSubjectScreen extends StatefulWidget {
  const StudentSubjectScreen({super.key});

  @override
  State<StudentSubjectScreen> createState() => _StudentSubjectScreenState();
}

class _StudentSubjectScreenState extends State<StudentSubjectScreen> {
  final _storageService = StorageService();
  String? _activeCategory; // null = "All"
  String? _topicFilter; // null = all topics, '' = no topic

  @override
  Widget build(BuildContext context) {
    final subject = _resolveSubject();

    if (subject == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Subject Content')),
        body: const AppErrorDisplay(
          failure: UnknownFailure(
            'No subject selected. Please go back and choose a subject '
            'from your dashboard.',
          ),
        ),
      );
    }

    final trackLabel = kTrackDefinitions[subject.programType]?.label ??
        subject.programType.name;

    return Scaffold(
      appBar: AppBar(
        title: Text(subject.name),
        actions: [
          IconButton(
            icon: const AppIcon(AppIcons.comments),
            tooltip: 'My questions',
            onPressed: () => _openQuestions(subject.id),
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Text(
              '$trackLabel · Year ${subject.year}, Semester ${subject.semester}',
              style: AppTypography.caption(context),
            ),
          ),

          SubjectProgressCard(subject: subject),

          ..._filters(subject),

          const Divider(height: 1),

          Expanded(
            child: _contentList(context, subject),
          ),
        ],
      ),
    );
  }
}
