import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';
import '../../../widgets/common/app_icon.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/utils/circular_issue_pdf.dart';
import '../../../core/utils/save_file.dart';
import '../../../data/models/balance_suggestion.dart';
import '../../../data/models/circular.dart';
import '../../../data/models/circular_class.dart';
import '../../../data/models/circular_class_for.dart';
import '../../../data/models/carried_balance.dart';
import '../../../data/models/circular_issue.dart';
import '../../../data/models/give_preview.dart';
import '../../../data/models/school_bio.dart';
import '../../../data/models/student_draft.dart';
import '../../../data/models/student_fee.dart';
import '../../../data/repositories/circular_earlier.dart';
import '../../../data/repositories/circular_repository.dart';
import '../../../data/repositories/fee_repository.dart';
import '../../../data/repositories/school_repository.dart';
import '../../../data/services/circular_file_service.dart';
import 'circular_action.dart';
import 'circular_class_choice.dart';
import 'circular_give_check_screen.dart';
import 'circular_issue_row.dart';
import 'circular_reason_dialog.dart';
import 'student_bio_values.dart';
import 'student_draft_screen.dart';

part 'circular_issue_actions.dart';
part 'circular_issue_actions_built.dart';
part 'circular_issue_actions_pick_and_send.dart';
part 'circular_issue_actions_give_all.dart';
part 'circular_issue_actions_view.dart';
part 'circular_issue_screen_by_key.dart';
part 'circular_issue_screen_list.dart';

/// Gives each student his own circular, built from his class or uploaded as
/// a picture or file (such as one typed in Word). Once given it is his: it
/// is corrected, never deleted, and every correction is logged.
class CircularIssueScreen extends StatefulWidget {
  final String semester;

  const CircularIssueScreen({super.key, required this.semester});

  @override
  State<CircularIssueScreen> createState() => _CircularIssueScreenState();
}

class _CircularIssueScreenState extends State<CircularIssueScreen> {
  final _repository = CircularRepository();
  final _files = CircularFileService();
  late final _fees = FeeRepository().watchAllCurrent();
  late final _classes = _repository.watchClasses(widget.semester);
  late final _issued = _repository.watchIssued(widget.semester);
  String _query = '';
  bool _busy = false;

  /// The class the Bursar chose for a student on this screen, by payment
  /// code. It only counts once the circular is given or corrected.
  final _chosen = <String, String>{};

  @override
  Widget build(BuildContext context) => StreamBuilder<List<StudentFee>>(
    stream: _fees,
    builder: (context, fees) => StreamBuilder<List<CircularClass>>(
      stream: _classes,
      builder: (context, classes) => StreamBuilder<Map<String, CircularIssue>>(
        stream: _issued,
        builder: (context, issued) => Scaffold(
          appBar: AppBar(title: const Text('Give circulars')),
          body: !fees.hasData || !classes.hasData || !issued.hasData
              ? const Center(child: CircularProgressIndicator())
              : _list(fees.data!, classes.data!, issued.data!),
        ),
      ),
    ),
  );
}
