import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/academic_structure.dart';
import '../../../core/constants/content_types.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../data/models/content_item.dart';
import '../../../data/models/subject.dart';
import '../../../data/services/storage_service.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/content_provider.dart';
import '../../../widgets/content/subject_progress_card.dart';
import '../../../widgets/common/app_empty_state.dart';
import '../../../widgets/common/app_error_display.dart';
import '../../../widgets/common/app_loading_indicator.dart';
import '../../../widgets/content/content_type_filter_chips.dart';
import '../../../widgets/content/topic_filter_chips.dart';
import '../../questions/tutor_questions_screen.dart';
import '../upload/category_picker.dart';
import 'content_item_tile.dart';
import '../../../widgets/common/overflow_menu.dart';

part 'tutor_subject_actions.dart';
part 'tutor_subject_actions_change_category.dart';
part 'tutor_subject_screen_top_children.dart';
part 'tutor_subject_screen_content_list.dart';

/// Tutor's live file list for a subject, with filters, open and manual archive.
class TutorSubjectScreen extends StatefulWidget {
  const TutorSubjectScreen({super.key});

  @override
  State<TutorSubjectScreen> createState() => _TutorSubjectScreenState();
}

class _TutorSubjectScreenState extends State<TutorSubjectScreen> {
  final _storageService = StorageService();
  String? _activeCategory; // null = "All"
  String? _topicFilter; // null = all topics, '' = no topic

  // --- Download and open ---

  // --- Archive ---

  // --- Build ---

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

    final trackLabel =
        kTrackDefinitions[subject.programType]?.label ?? subject.programType.name;

    return Scaffold(
      appBar: AppBar(
        title: Text(subject.name),
        actions: _appBarActions(context, subject),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ..._headerChildren(context, subject, trackLabel),
          _contentList(context, subject),
        ],
      ),
    );
  }
}
