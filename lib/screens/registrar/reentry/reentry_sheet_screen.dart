import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/utils/admission_number.dart';
import '../../../core/utils/admission_number_suggester.dart';
import '../../../data/models/intake.dart';
import '../../../data/models/reentry.dart';
import '../../../data/models/student_record.dart';
import '../../../data/repositories/intake_repository.dart';
import '../../../data/repositories/student_reentry_repository.dart';
import '../../../data/repositories/student_repository.dart';
import '../../../widgets/common/app_loading_indicator.dart';
import 'reentry_confirm_dialog.dart';
import 'reentry_form.dart';

part 'reentry_sheet_screen_reentry_sheet_screen.dart';

part 'reentry_sheet_screen_s.dart';
part 'reentry_sheet_screen_submit.dart';

class _ReentrySheetScreenState extends State<ReentrySheetScreen> {
  final _repository = StudentReentryRepository();
  final _reason = TextEditingController();
  final _set = TextEditingController();
  final _number = TextEditingController();

  List<Intake>? _intakes;
  String? _intake;
  int? _year;
  int? _semester;

  /// Set once the Registrar picks a class, so a suggestion never overrides it.
  bool _classTouched = false;
  String? _classNote;
  Timer? _classTimer;
  bool _loadFailed = false;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _set.addListener(_scheduleClassSuggestion);
    _load();
  }

  @override
  void dispose() {
    _classTimer?.cancel();
    _reason.dispose();
    _set.dispose();
    _number.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final intakes = _intakes;
    return Scaffold(
      appBar: AppBar(title: Text('Re-entry: ${_kind.label}')),
      body: _loadFailed
          ? const Padding(
              padding: EdgeInsets.all(16),
              child: Text('Could not load the intakes. Go back and try again.'),
            )
          : intakes == null
              ? const AppLoadingIndicator()
              : ReentryForm(
                  student: _s,
                  intakes: intakes,
                  reason: _reason,
                  setController: _set,
                  number: _number,
                  intake: _intake,
                  year: _year,
                  semester: _semester,
                  classNote: _classTouched ? null : _classNote,
                  error: _error,
                  busy: _busy,
                  onIntakeChanged: _onIntakeChanged,
                  onYearChanged: _onYearChanged,
                  onSemesterChanged: _onSemesterChanged,
                  onSubmit: _submit,
                ),
    );
  }
}
