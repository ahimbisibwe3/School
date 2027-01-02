import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_failure.dart';
import '../../../data/models/publish_rules.dart';
import '../../../data/repositories/semester_calendar_repository.dart';
import '../../../data/repositories/student_repository.dart';
import '../../../data/repositories/uhpab_publish_repository.dart';
import '../../../widgets/common/app_loading_indicator.dart';
import '../../../widgets/staff/section_drawers.dart';
import 'public_figures_screen.dart';
import 'publish_summary_card.dart';

part 'uhpab_publish_screen_can_publish.dart';
part 'uhpab_publish_screen_content.dart';
part 'uhpab_publish_screen_stages.dart';
part 'uhpab_publish_screen_confirm.dart';
part 'uhpab_publish_screen_stages_more.dart';

/// The word the Registrar types to confirm publishing.
const String kPublishWord = 'PUBLISH';

enum _Stage { pick, loading, summary, confirm, publishing, done }

/// Publishing a semester's UHPAB results (Registrar, or an assistant while
/// Auto-verify is on), which is final:
/// pick the semester, read what the rules would do (with names), then a
/// warning, a tick that the marks were verified, and typing PUBLISH. Students
/// see results only after this.
class UhpabPublishScreen extends StatefulWidget {
  const UhpabPublishScreen({super.key});

  @override
  State<UhpabPublishScreen> createState() => _UhpabPublishScreenState();
}

class _UhpabPublishScreenState extends State<UhpabPublishScreen> {
  final _repository = UhpabPublishRepository();
  final _typed = TextEditingController();

  _Stage _stage = _Stage.pick;
  String? _semesterKey;
  PublishPlan? _plan;
  List<String> _unregistered = const [];
  String? _error;
  bool _verified = false;
  bool _alreadyRecorded = false;
  int _done = 0;
  int _total = 0;

  @override
  void initState() {
    super.initState();
    SemesterCalendarRepository().watch().first.then((calendar) {
      if (mounted && _semesterKey == null) {
        setState(() => _semesterKey = calendar.startsOn);
      }
    }, onError: (_) {});
  }

  @override
  void dispose() {
    _typed.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Publish UHPAB results')),
      drawer: appDrawer(context, current: 'publish-results'),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          ..._content(context),
        ],
      ),
    );
  }
}
