import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_failure.dart';
import '../../../data/models/admission.dart';
import '../../../data/services/admission_api.dart';
import '../../../widgets/common/app_error_display.dart';
import '../../../widgets/common/action_stack.dart';

part 'interview_section_record.dart';
part 'interview_section_record_more.dart';

/// The interview result for one application. Admission opens once it is
/// "passed"; the applicant is told either way.
class InterviewSection extends StatefulWidget {
  final AdmissionRecord record;
  final AdmissionApi api;
  final ValueChanged<String> onChanged;

  const InterviewSection({
    super.key,
    required this.record,
    required this.api,
    required this.onChanged,
  });

  @override
  State<InterviewSection> createState() => _InterviewSectionState();
}

class _InterviewSectionState extends State<InterviewSection> {
  late String _result = widget.record.interviewResult;
  late String _note = widget.record.interviewNote;
  late num? _score = widget.record.interviewScore;
  AppFailure? _error;
  bool _busy = false;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 16, bottom: 4),
            child: Text('Interview',
                style: Theme.of(context).textTheme.titleMedium),
          ),
          Text(switch (_result) {
            'passed' => 'Passed, ${_scoreText(_score)}. '
                'The applicant has been told.',
            'not_admitted' => _score == null
                ? 'Not admitted: $_note'
                : 'Not admitted (${_scoreText(_score)}): $_note',
            _ => 'Not recorded yet. Record the result to open admission.',
          }),
          if (widget.record.admittedNumber.isEmpty)
            ActionStack(
              children: [
                ElevatedButton(
                  onPressed: _busy ? null : () => _record('passed'),
                  child: Text(_result == 'passed' ? 'Change score' : 'Passed'),
                ),
                if (_result != 'not_admitted')
                  OutlinedButton(
                    onPressed: _busy ? null : () => _record('not_admitted'),
                    child: const Text('Not admitted'),
                  ),
              ],
            ),
          if (_error != null) AppInlineError(failure: _error!),
        ],
      );
}
