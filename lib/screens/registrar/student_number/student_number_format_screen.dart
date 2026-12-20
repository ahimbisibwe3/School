import 'package:material_ui/material_ui.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/utils/staff_access.dart';
import '../../../core/utils/student_number.dart';
import '../../../data/repositories/student_number_repository.dart';
import '../../../data/repositories/student_repository.dart';
import '../../../widgets/common/app_error_display.dart';
import '../../../widgets/common/app_loading_indicator.dart';

part 'student_number_format_actions.dart';
part 'student_number_format_screen_typed.dart';
part 'student_number_format_screen_fields.dart';
part 'student_number_format_screen_save.dart';

/// The Academic Registrar sets, edits or deletes the student number formats.
class StudentNumberFormatScreen extends StatefulWidget {
  const StudentNumberFormatScreen({super.key});

  @override
  State<StudentNumberFormatScreen> createState() =>
      _StudentNumberFormatScreenState();
}

class _StudentNumberFormatScreenState extends State<StudentNumberFormatScreen> {
  final _repository = StudentNumberRepository();
  final _formKey = GlobalKey<FormState>();
  final _fields = <TextEditingController>[];
  final _sample = TextEditingController();
  List<String> _saved = [];
  bool _loaded = false;
  bool _busy = false;
  String? _note;
  AppFailure? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    for (final c in _fields) {
      c.dispose();
    }
    _sample.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Student number format')),
      body: !_loaded
          ? (_error == null
              ? const AppLoadingIndicator()
              : Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AppInlineError(failure: _error!),
                      TextButton(
                        onPressed: _load,
                        child: const Text('Try again'),
                      ),
                    ],
                  ),
                ))
          : Form(
              key: _formKey,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Use # for a digit, @ for a letter and * for either. '
                      'Everything else is typed as it appears.\n'
                      'Example: @@@##/U028/@@@/### fits JAN21/U028/CCN/002',
                    ),
                    const SizedBox(height: 8),
                    Text(_saved.isEmpty
                        ? 'No format set. Any well-formed number is accepted.'
                        : 'In use: ${_saved.join(' or ')}'),
                    ..._formatFields(),
                    ..._trialAndSave(context),
                  ],
                ),
              ),
            ),
    );
  }
}
