import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_failure.dart';
import '../../../data/models/admission.dart';
import '../../../data/services/admission_api.dart';
import '../../../widgets/common/app_error_display.dart';

part 'interview_section_record.dart';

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
            'passed' => 'Passed. The applicant has been told.',
            'not_admitted' => 'Not admitted: $_note',
            _ => 'Not recorded yet. Record the result to open admission.',
          }),
          if (widget.record.admittedNumber.isEmpty)
            Wrap(
              spacing: 8,
              children: [
                if (_result != 'passed')
                  ElevatedButton(
                    onPressed: _busy ? null : () => _record('passed'),
                    child: const Text('Passed'),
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
