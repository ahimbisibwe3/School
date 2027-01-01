import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/utils/admission_number.dart';
import '../../../data/models/student_interview.dart';
import '../../../data/repositories/student_interview_repository.dart';
import '../../../widgets/common/app_error_display.dart';
import 'student_account_section.dart';
import '../../../widgets/common/action_stack.dart';

part 'student_interview_section_widgets.dart';
part 'student_interview_section_load.dart';

class _StudentInterviewSectionState extends State<StudentInterviewSection> {
  final _repository = StudentInterviewRepository();
  late final String _key = AdmissionNumber.bioKey(widget.admissionNumber);
  StudentInterview? _interview;
  bool _loading = true;
  bool _busy = false;
  AppFailure? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final interview = _interview;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 16, bottom: 4),
          child: Text('Interview',
              style: Theme.of(context).textTheme.titleMedium),
        ),
        if (_loading)
          const Text('Loading…')
        else
          Text(interview == null
              ? 'Not recorded yet. Record the result once the administration '
                  'has marked the interview.'
              : 'Passed, ${StudentInterview.scoreText(interview.score)}.'),
        if (!_loading)
          ActionStack(
            children: [
              ElevatedButton(
                onPressed: _busy ? null : _record,
                child: Text(interview == null
                    ? 'Interview passed'
                    : 'Change score'),
              ),
              if (interview != null && widget.canSendLink)
                OutlinedButton(
                  onPressed: _busy
                      ? null
                      : () => StudentAccountSection(
                            admissionNumber: widget.admissionNumber,
                            senior: widget.canReset,
                          ).sendInterviewResult(context, interview.score),
                  child: const Text('Send result and link'),
                ),
            ],
          ),
        if (!_loading && interview != null && !widget.canSendLink)
          const Text('Ask the Registrar’s office to send the result and activation link.'),
        if (_error != null) AppInlineError(failure: _error!),
      ],
    );
  }
}
