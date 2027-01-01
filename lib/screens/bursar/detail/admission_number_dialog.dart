import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/constants/academic_structure.dart';
import '../../../core/utils/admission_number.dart';
import '../../../core/utils/admission_number_suggestion.dart';
import '../../../providers/enrolled_students_provider.dart';
import '../../../data/repositories/fee_repository.dart';
import '../../../widgets/common/app_error_display.dart';
import '../../../widgets/forms/app_text_field.dart';

part 'admission_number_dialog_suggest.dart';

class AdmissionNumberDialog extends StatefulWidget {
  final FeeRepository repository;
  final String paymentNumber;

  /// Who it is for, so the Registrar's number for them can be offered.
  final String? studentName;
  final ProgramType? programme;
  const AdmissionNumberDialog({
    super.key,
    required this.repository,
    required this.paymentNumber,
    this.studentName,
    this.programme,
  });

  @override
  State<AdmissionNumberDialog> createState() => _AdmissionNumberDialogState();
}

class _AdmissionNumberDialogState extends State<AdmissionNumberDialog> {
  final _formKey = GlobalKey<FormState>();
  final _admissionNumber = TextEditingController();
  AppFailure? _error;
  bool _busy = false;
  bool _suggested = false;

  @override
  void initState() {
    super.initState();
    _suggest();
  }

  @override
  void dispose() {
    _admissionNumber.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add admission number'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_suggested
                ? "Taken from the Registrar's record. Check it carefully. It cannot be changed afterwards."
                : 'Check it carefully. It cannot be changed afterwards.'),
            AppTextField(
              controller: _admissionNumber,
              label: 'Admission number',
              validator: (v) => AdmissionNumber.basicError(v ?? ''),
            ),
            if (_error != null) AppInlineError(failure: _error!),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _busy ? null : _save,
          child: const Text('Save'),
        ),
      ],
    );
  }
}
