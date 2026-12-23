import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../../core/constants/academic_structure.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/utils/admission_number.dart';
import '../../../core/utils/admission_number_suggester.dart';
import '../../../data/models/admission.dart';
import '../../../data/models/circular_semester_dates.dart';
import '../../../data/models/semester_end.dart';
import '../../../data/repositories/semester_calendar_repository.dart';
import '../../../data/repositories/structure_repository.dart';
import '../../../data/models/intake.dart';
import '../../../data/models/office_alert.dart';
import '../../../data/models/student_contact.dart';
import '../../../data/repositories/intake_repository.dart';
import '../../../data/repositories/student_bio_repository.dart';
import '../../../data/repositories/student_contact_repository.dart';
import '../../../data/repositories/student_repository.dart';
import '../../../data/services/admission_api.dart';
import '../../../widgets/common/app_error_display.dart';
import '../../../widgets/forms/app_text_field.dart';
import '../admission_number_prefix_check.dart';
import 'admission_letter_form.dart';

part 'admit_applicant_screen_track_label.dart';
part 'admit_applicant_screen_admit.dart';
part 'admit_applicant_screen_sure.dart';

/// Registers an applicant as a first-year student: the same record the
/// Registrar makes by hand, with the bio data and photo carried over.
class AdmitApplicantScreen extends StatefulWidget {
  final AdmissionRecord record;
  final Uint8List? photo;

  const AdmitApplicantScreen({super.key, required this.record, this.photo});

  @override
  State<AdmitApplicantScreen> createState() => _AdmitApplicantScreenState();
}

class _AdmitApplicantScreenState extends State<AdmitApplicantScreen> {
  final _api = AdmissionApi();
  final _students = StudentRepository();
  final _number = TextEditingController();
  final _set = TextEditingController();
  final _letter = AdmissionLetterControllers();

  Intake? _intake;
  ProgramType? _track;
  AppFailure? _error;
  bool _busy = true;
  // Set once the student exists, so a retry never registers twice.
  String? _created;
  // The subject list last filled in for the programme, so a later change of
  // programme replaces only what the Registrar has not edited.
  String _suggestedSubjects = '';
  final List<String> _missed = [];

  @override
  void initState() {
    super.initState();
    for (final track in kAllTracks) {
      if (widget.record.programmes.isNotEmpty &&
          track.type.name == widget.record.programmes.first) {
        _track = track.type;
      }
    }
    _letter.className.text = _trackLabel();
    _letter.semester.text =
        'Semester 1, ${intakeTitle(widget.record.intake)}';
    _load();
  }

  @override
  void dispose() {
    _api.close();
    _number.dispose();
    _set.dispose();
    _letter.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Admit applicant')),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(widget.record.fullName,
                  style: Theme.of(context).textTheme.titleMedium),
              Text('${intakeTitle(widget.record.intake)}, year 1 semester 1'),
              const SizedBox(height: 12),
              DropdownButtonFormField<ProgramType>(
                initialValue: _track,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Programme (in the order they chose)',
                ),
                items: [
                  for (final name in widget.record.programmes)
                    for (final track in kAllTracks)
                      if (track.type.name == name)
                        DropdownMenuItem(
                          value: track.type,
                          child: Text(track.label),
                        ),
                ],
                onChanged: _busy || _created != null
                    ? null
                    : (value) {
                        setState(() => _track = value);
                        _letter.className.text = _trackLabel();
                        _suggest();
                        _suggestSubjects();
                      },
              ),
              const SizedBox(height: 12),
              AppTextField(controller: _number, label: 'Admission number'),
              const SizedBox(height: 12),
              AppTextField(
                controller: _set,
                label: 'Set (optional)',
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
              ),
              const SizedBox(height: 20),
              AdmissionLetterForm(
                controllers: _letter,
                enabled: !_busy && _created == null,
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: _busy ? null : _saveWording,
                  child: const Text(
                    'Use this requirements and school information for every letter',
                  ),
                ),
              ),
              if (_error != null) AppInlineError(failure: _error!),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _busy ? null : _admit,
                child: _busy
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(_created == null
                        ? 'Admit'
                        : 'Try again to mark the application'),
              ),
            ],
          ),
        ),
      );
}
