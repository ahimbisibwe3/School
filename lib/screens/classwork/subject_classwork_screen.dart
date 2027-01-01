import 'package:material_ui/material_ui.dart';

import '../../core/errors/app_failure.dart';
import '../../data/services/student_account_api.dart';
import '../../widgets/common/app_loading_indicator.dart';
import 'classwork_defaults.dart';
import 'classwork_marks_screen.dart';
import 'classwork_text.dart';

part 'subject_classwork_screen_load.dart';
part 'subject_classwork_screen_body.dart';

/// One subject's classwork. The assigned tutor edits; the office only views.
class SubjectClassworkScreen extends StatefulWidget {
  final String subjectId;
  final String subjectName;
  const SubjectClassworkScreen({
    super.key,
    required this.subjectId,
    required this.subjectName,
  });

  @override
  State<SubjectClassworkScreen> createState() => _SubjectClassworkScreenState();
}

class _SubjectClassworkScreenState extends State<SubjectClassworkScreen> {
  final _api = StudentAccountApi();
  late Future<Map<String, dynamic>> _data = _load();

  @override
  void dispose() {
    _api.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>>(
      future: _data,
      builder: (context, snap) {
        final data = snap.data;
        final canEdit = data?['canEdit'] == true;
        return Scaffold(
          appBar: AppBar(title: Text(widget.subjectName)),
          floatingActionButton: canEdit
              ? FloatingActionButton.extended(
                  onPressed: _create,
                  icon: const Icon(Icons.add),
                  label: const Text('New classwork'),
                )
              : null,
          body: _body(snap, data, canEdit),
        );
      },
    );
  }
}
